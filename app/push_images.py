# ==============================================================================
# File       : push_images.py
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : Build the shop helpdesk images on the laptop and push them to
#              Amazon ECR, so the server in AWS can pull them.
# Tech Stack : Python 3.10, boto3, Docker, Amazon ECR
# Needs      : Docker running, aws configure done, ECR repositories created
# Run        : python push_images.py 1.1
# ==============================================================================
import base64
import subprocess
import sys

import boto3

REGION = "us-east-1"
IMAGES = ["shop-api", "shop-chat"]


def run(cmd, stdin_text=None):
    # run one command, stop the script if it fails
    result = subprocess.run(cmd, input=stdin_text, text=True)
    if result.returncode != 0:
        sys.exit(f"Failed: {' '.join(cmd[:2])}")


def ecr_login():
    # get a 12 hour ECR password from AWS and hand it to docker
    token = boto3.client("ecr", region_name=REGION).get_authorization_token()
    data = token["authorizationData"][0]
    user, password = base64.b64decode(data["authorizationToken"]).decode().split(":", 1)
    registry = data["proxyEndpoint"].replace("https://", "")
    run(["docker", "login", "--username", user, "--password-stdin", registry], password)
    return registry


def main():
    # build everything first, push only if all builds worked
    if len(sys.argv) != 2:
        sys.exit("Usage: python push_images.py <version>, for example 1.1")
    version = sys.argv[1]

    for name in IMAGES:
        print(f"\n[build] {name}:{version}")
        run(["docker", "build", "--platform", "linux/amd64", "--provenance=false",
             "-t", f"{name}:{version}", f"./{name}"])

    print("\n[login] ECR")
    registry = ecr_login()

    for name in IMAGES:
        remote = f"{registry}/{name}:{version}"
        print(f"\n[push] {name}:{version}")
        run(["docker", "tag", f"{name}:{version}", remote])
        run(["docker", "push", remote])

    print(f"\nDone: {len(IMAGES)} images pushed with version {version}")


if __name__ == "__main__":
    main()
