# ==============================================================================
# File       : common.py
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : Database connection and text embedding, shared by the API and the
#              policy loader so both always use the same settings.
# Tech Stack : Python 3.10, psycopg 3, pgvector, boto3, Amazon Bedrock (Titan v2)
# Needs      : PostgreSQL with pgvector; AWS credentials allowed to call Bedrock
# Run        : imported by rag_api.py and load_policy.py
# ==============================================================================
import getpass
import json
import os

import boto3
import numpy as np
import psycopg

AWS_REGION = os.getenv("AWS_REGION", "us-east-1")
EMBED_MODEL = os.getenv("EMBED_MODEL", "amazon.titan-embed-text-v2:0")
VECTOR_SIZE = 1024

DB_HOST = os.getenv("DB_HOST", "localhost")
DB_PORT = os.getenv("DB_PORT", "5432")
DB_NAME = os.getenv("DB_NAME", "shopdesk")
DB_USER = os.getenv("DB_USER", "shopdesk")

bedrock = boto3.client("bedrock-runtime", region_name=AWS_REGION)


def db_password():
    # in AWS the container gets it from Secrets Manager, on a laptop we ask
    return os.getenv("DB_PASSWORD") or getpass.getpass(f"Password for {DB_USER}@{DB_HOST}: ")


def connect():
    # open one connection to the shop database
    return psycopg.connect(host=DB_HOST, port=DB_PORT, dbname=DB_NAME,
                           user=DB_USER, password=db_password())


def embed(text):
    # one text in, one unit-length Titan vector out
    body = json.dumps({"inputText": text, "dimensions": VECTOR_SIZE, "normalize": True})
    resp = bedrock.invoke_model(modelId=EMBED_MODEL, body=body)
    return np.array(json.loads(resp["body"].read())["embedding"], dtype=np.float32)
