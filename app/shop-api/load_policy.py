# ==============================================================================
# File       : load_policy.py
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : Load the shop policy into PostgreSQL so the helpdesk can search it
#              by meaning. Run it once at setup and again when the policy changes.
# Tech Stack : Python 3.10, psycopg 3, pgvector, boto3, Amazon Bedrock (Titan v2)
# Needs      : PostgreSQL with pgvector; policy text in a local file or in S3
# Run        : python load_policy.py
# ==============================================================================
import os

import boto3
from pgvector.psycopg import register_vector

from common import VECTOR_SIZE, connect, embed

# a local file name, or an S3 address like s3://bucket/shop_policy.txt
POLICY_SOURCE = os.getenv("POLICY_SOURCE", "shop_policy.txt")
CHECK_QUESTION = "Do you deliver to Mysore?"


def read_policy(source):
    # read the policy text from S3 or from disk
    if source.startswith("s3://"):
        bucket, key = source[5:].split("/", 1)
        return boto3.client("s3").get_object(Bucket=bucket, Key=key)["Body"].read().decode("utf-8")
    with open(source, encoding="utf-8") as f:
        return f.read()


def split_sections(text):
    # one section per paragraph, numbered S1, S2, ...
    parts = [p.strip() for p in text.replace("\r\n", "\n").split("\n\n") if p.strip()]
    return [(f"S{i}", part) for i, part in enumerate(parts, start=1)]


def create_table(conn):
    # turn on pgvector and make the table if this is the first run
    conn.execute("CREATE EXTENSION IF NOT EXISTS vector")
    conn.execute(f"""
        CREATE TABLE IF NOT EXISTS policy_chunks (
            section_id  text PRIMARY KEY,
            content     text NOT NULL,
            embedding   vector({VECTOR_SIZE}) NOT NULL,
            loaded_at   timestamptz NOT NULL DEFAULT now()
        )""")
    conn.commit()


def save_sections(conn, rows):
    # swap old rows for new ones in one transaction, so readers never see a gap
    with conn.transaction():
        conn.execute("DELETE FROM policy_chunks")
        with conn.cursor() as cur:
            cur.executemany(
                "INSERT INTO policy_chunks (section_id, content, embedding) VALUES (%s, %s, %s)", rows)


def closest_sections(conn, question, limit=3):
    # the policy sections nearest in meaning to the question
    vec = embed(question)
    return conn.execute("""
        SELECT section_id, 1 - (embedding <=> %s) AS score
        FROM policy_chunks ORDER BY embedding <=> %s LIMIT %s""", (vec, vec, limit)).fetchall()


def main():
    # read, split, embed, save, then try one search
    sections = split_sections(read_policy(POLICY_SOURCE))
    if not sections:
        raise SystemExit(f"No text found in {POLICY_SOURCE}, nothing loaded")
    print(f"[read]  {len(sections)} sections from {POLICY_SOURCE}")

    with connect() as conn:
        create_table(conn)
        register_vector(conn)
        conn.commit()

        rows = [(sid, text, embed(text)) for sid, text in sections]
        print(f"[embed] {len(rows)} vectors of {VECTOR_SIZE} numbers")
        save_sections(conn, rows)
        count = conn.execute("SELECT count(*) FROM policy_chunks").fetchone()[0]
        print(f"[save]  {count} rows in policy_chunks")

        print(f"[check] {CHECK_QUESTION}")
        for sid, score in closest_sections(conn, CHECK_QUESTION):
            print(f"        {sid}  score {score:.2f}")


if __name__ == "__main__":
    main()
