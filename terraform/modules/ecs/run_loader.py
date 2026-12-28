# ==============================================================================
# File       : modules/ecs/run_loader.py
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : Run the policy loader once as a Fargate task, wait for it to
#              finish and fail the deployment if it did not work.
# Tech Stack : Python 3.10, boto3, Amazon ECS, CloudWatch Logs
# Needs      : called by Terraform, which sets the LOADER_ values
# Run        : python run_loader.py
# ==============================================================================

import os
import sys
import time

import boto3
from botocore.exceptions import ClientError

REGION = os.environ["LOADER_REGION"]
CLUSTER = os.environ["LOADER_CLUSTER"]
TASK_DEFINITION = os.environ["LOADER_TASK_DEFINITION"]
SUBNETS = os.environ["LOADER_SUBNETS"].split(",")
SECURITY_GROUP = os.environ["LOADER_SECURITY_GROUP"]
LOG_GROUP = os.environ["LOADER_LOG_GROUP"]

TRIES = 4
WAIT_SECONDS = 20
MAX_MINUTES = 10

ecs = boto3.client("ecs", region_name=REGION)
logs = boto3.client("logs", region_name=REGION)


def start_task():
    # ask ECS to start one loader and return its ID
    resp = ecs.run_task(
        cluster=CLUSTER,
        taskDefinition=TASK_DEFINITION,
        launchType="FARGATE",
        count=1,
        networkConfiguration={"awsvpcConfiguration": {
            "subnets": SUBNETS, "securityGroups": [SECURITY_GROUP], "assignPublicIp": "DISABLED"}},
    )
    if resp["failures"]:
        raise RuntimeError(resp["failures"][0].get("reason", "unknown reason"))
    return resp["tasks"][0]["taskArn"]


def wait_until_stopped(task_arn):
    # check every 10 seconds until the task ends
    deadline = time.time() + MAX_MINUTES * 60
    while time.time() < deadline:
        found = ecs.describe_tasks(cluster=CLUSTER, tasks=[task_arn])["tasks"]
        if found and found[0]["lastStatus"] == "STOPPED":
            return found[0]
        time.sleep(10)
    raise RuntimeError(f"loader still running after {MAX_MINUTES} minutes")


def print_log(task_arn):
    # show what the loader printed
    stream = f"loader/loader/{task_arn.split('/')[-1]}"
    try:
        for event in logs.get_log_events(logGroupName=LOG_GROUP, logStreamName=stream,
                                         startFromHead=True)["events"]:
            print(f"  {event['message']}")
    except ClientError:
        print("  (no log, the container did not start)")


def main():
    # new roles can take a few seconds to work, so try more than once
    for attempt in range(1, TRIES + 1):
        try:
            print(f"[loader] try {attempt} of {TRIES}")
            task_arn = start_task()
            task = wait_until_stopped(task_arn)
            print_log(task_arn)
            if task["containers"][0].get("exitCode") == 0:
                print("[loader] policy loaded")
                return
            print(f"[loader] failed: {task.get('stoppedReason', 'no reason given')}")
        except (ClientError, RuntimeError) as e:
            print(f"[loader] failed: {e}")
        if attempt < TRIES:
            time.sleep(WAIT_SECONDS)
    sys.exit("[loader] giving up, the policy was not loaded")


if __name__ == "__main__":
    main()
