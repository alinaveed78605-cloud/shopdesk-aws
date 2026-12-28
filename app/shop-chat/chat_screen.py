# ==============================================================================
# File       : chat_screen.py
# Author     : Ali Naveed
# Date       : 2026-12-22
# UseCase    : Customer chat screen for the shop helpdesk. The customer types a
#              question, the page calls the helpdesk API and shows the answer
#              with the policy rule it came from.
# Tech Stack : Python 3.10, Streamlit, httpx
# Needs      : helpdesk API reachable at API_URL (shop-api container or uvicorn)
# Run        : streamlit run chat_screen.py
# ==============================================================================
import os
import re

import httpx
import streamlit as st

# where the API lives; set by docker compose, falls back to a local run
API_URL = os.getenv("API_URL", "http://localhost:8000")

EXAMPLES = [
    "Do you deliver to Mysore?",
    "What is the warranty on a table fan?",
    "Can I pay cash for an 8000 rupee order?",
    "My mixer stopped working after 10 days. Can I return it?",
]

st.set_page_config(page_title="Shop Helpdesk")


def api_health():
    # ask the API if it is up; None means offline
    try:
        r = httpx.get(f"{API_URL}/health", timeout=5)
        return r.json() if r.status_code == 200 else None
    except httpx.HTTPError:
        return None


def api_ask(question):
    # send one question; turn every failure into a message the customer can read
    try:
        r = httpx.post(f"{API_URL}/ask", json={"question": question}, timeout=120)
    except httpx.HTTPError:
        return {"error": "The helpdesk is offline right now. Please try again later."}
    if r.status_code == 422:
        return {"error": "Please type a question between 1 and 300 characters."}
    if r.status_code != 200:
        return {"error": f"Something went wrong (HTTP {r.status_code}). Please try again."}
    return r.json()


@st.cache_data(show_spinner=False)
def api_section(section_id):
    # policy text for a citation; cached because it never changes while running
    try:
        r = httpx.get(f"{API_URL}/sections/{section_id}", timeout=5)
        return r.json()["text"] if r.status_code == 200 else None
    except httpx.HTTPError:
        return None


def show_message(m):
    # draw one chat bubble, with a source box if the answer has citations
    with st.chat_message(m["role"]):
        st.markdown(m["content"])
        if m.get("sources"):
            with st.expander("Source from our policy"):
                for sid, text in m["sources"]:
                    st.markdown(f"**[{sid}]** {text}")


def build_bot_message(result):
    # API reply -> chat message: strip the [S3] tags, attach the rule text
    if "error" in result:
        return {"role": "assistant", "content": result["error"]}
    clean = re.sub(r"\s*\[S\d+\]", "", result["answer"]).strip()
    sources = []
    for sid in result["citations"]:
        text = api_section(sid)
        if text:
            sources.append((sid, text))
    return {"role": "assistant", "content": clean, "sources": sources}


# sidebar: bot status, example questions, clear button
question = None
health = api_health()
with st.sidebar:
    st.header("Shop Helpdesk")
    if health:
        st.success("Bot online")
        st.caption(f"Chat model: {health['chat_model']}  \nEmbed model: {health['embed_model']}  \n"
                   f"Policy sections: {health['policy_sections']}")
    else:
        st.error("Bot offline. The helpdesk API is not reachable.")

    st.subheader("Try asking")
    for ex in EXAMPLES:
        if st.button(ex, use_container_width=True):
            question = ex

    if st.button("Clear chat", use_container_width=True):
        st.session_state.messages = []
        st.rerun()
    st.caption("Answers come only from the shop policy.")

# main chat area
st.title("Shop Helpdesk")
st.caption("Ask about returns, refunds, delivery, warranty, cancellations or payments.")

# streamlit reruns this file on every click, so the chat lives in session_state
if "messages" not in st.session_state or not st.session_state.messages:
    st.session_state.messages = [{"role": "assistant", "content": "Hi! How can I help you today?"}]

for m in st.session_state.messages:
    show_message(m)

typed = st.chat_input("Type your question...")
if typed:
    question = typed

if question:
    user_msg = {"role": "user", "content": question}
    st.session_state.messages.append(user_msg)
    show_message(user_msg)

    with st.chat_message("assistant"):
        with st.spinner("Checking our policy..."):
            result = api_ask(question)

    st.session_state.messages.append(build_bot_message(result))
    st.rerun()
