# ==============================================================================
# File       : bedrock_test_check.py
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : Smoke test for Amazon Bedrock: confirm the embedding model answers
#              and see which chat models this account can call, before the
#              helpdesk is deployed.
# Tech Stack : Python 3.10, boto3, Amazon Bedrock (Titan Embeddings v2, Nova)
# Needs      : aws configure done; IAM user allowed to call Bedrock; pip install boto3
# Run        : python bedrock_test_check.py
# ==============================================================================
import json

import boto3
from botocore.exceptions import ClientError

REGION = "us-east-1"
EMBED_MODEL = "amazon.titan-embed-text-v2:0"

# chat models to try, cheapest first; the helpdesk runs on nova-pro
CHAT_CANDIDATES = [
    "us.amazon.nova-micro-v1:0",
    "us.amazon.nova-lite-v1:0",
    "us.amazon.nova-pro-v1:0",
]

client = boto3.client("bedrock-runtime", region_name=REGION)


def embed(text):
    # one text in, one vector out
    body = json.dumps({"inputText": text, "dimensions": 1024, "normalize": True})
    resp = client.invoke_model(modelId=EMBED_MODEL, body=body)
    return json.loads(resp["body"].read())["embedding"]


def chat(model_id, question):
    # one question in, the answer text and token counts out
    resp = client.converse(
        modelId=model_id,
        messages=[{"role": "user", "content": [{"text": question}]}],
        inferenceConfig={"temperature": 0, "maxTokens": 100},
    )
    text = resp["output"]["message"]["content"][0]["text"].strip()
    return text, resp["usage"]


print(f"Region: {REGION}\n")

# embedding check
try:
    vec = embed("Do you deliver to Mysore?")
    print(f"Embedding OK  | model: {EMBED_MODEL} | vector length: {len(vec)}")
except ClientError as e:
    print(f"Embedding FAILED | {e.response['Error']['Code']}: {e.response['Error']['Message']}")

# chat check: try every candidate so we can see all the options at once
working = []
for model_id in CHAT_CANDIDATES:
    try:
        answer, usage = chat(model_id, "Reply with exactly: Bedrock is working.")
        working.append(model_id)
        print(f"Chat OK       | model: {model_id}")
        print(f"              | answer: {answer}")
        print(f"              | tokens in/out: {usage['inputTokens']}/{usage['outputTokens']}")
    except ClientError as e:
        print(f"Chat FAILED   | model: {model_id}")
        print(f"              | {e.response['Error']['Code']}: {e.response['Error']['Message']}")

print(f"\nWorking chat models: {len(working)} of {len(CHAT_CANDIDATES)}")
for model_id in working:
    print(f"  {model_id}")
