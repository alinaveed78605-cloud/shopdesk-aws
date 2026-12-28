# ==============================================================================
# File       : compare_models.py
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : Pick the chat model for the shop helpdesk. Asks several Bedrock
#              models the same policy questions and counts the right answers.
# Tech Stack : Python 3.10, boto3, Amazon Bedrock, rag_api.py
# Needs      : rag_api.py in this folder, policy loaded in the database, aws configure done
# Run        : python compare_models.py
# ==============================================================================

import rag_api

MODELS = [
    "us.amazon.nova-lite-v1:0",
    "us.amazon.nova-2-lite-v1:0",
    "us.amazon.nova-pro-v1:0",
]

# question and the word the answer should start with
TESTS = [
    ("Can I return a mixer after 10 days?", "yes"),
    ("I received my mixer 10 days ago and it is unused. Can I return it?", "yes"),
    ("Can I return a mixer after 20 days?", "no"),
    ("Can I pay cash on delivery for a 4000 rupee order?", "yes"),
    ("Can I pay cash on delivery for an 8000 rupee order?", "no"),
    ("Do you deliver to Delhi?", "no"),
]


def test_model(model_id):
    # ask every question with one model and return how many were right
    rag_api.CHAT_MODEL = model_id
    passed = 0
    for question, expected in TESTS:
        answer = rag_api.answer_question(question)["answer"]
        ok = answer.lower().startswith(expected)
        passed += ok
        print(f"  {'PASS' if ok else 'FAIL'} | want {expected:<3} | {question}")
        print(f"       | {answer}")
    return passed


def main():
    # run all models, then print the scores together
    scores = {}
    for model_id in MODELS:
        print(f"\nModel: {model_id}")
        try:
            scores[model_id] = f"{test_model(model_id)}/{len(TESTS)}"
        except Exception as e:
            scores[model_id] = "not usable"
            print(f"  ERROR | {type(e).__name__}: {e}")

    print("\nSUMMARY")
    for model_id, score in scores.items():
        print(f"  {model_id:<30} {score}")


if __name__ == "__main__":
    main()
