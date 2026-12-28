# ==============================================================================
# File       : Dockerfile
# Author     : Ali Naveed
# Date       : 2026-12-22
# UseCase    : Package the shop helpdesk chat screen so it runs on any machine.
# Tech Stack : Docker, Python 3.10 slim, Streamlit
# Needs      : chat_screen.py and requirements.txt in this folder
# Run        : docker build -t shop-chat:2.0 .
# ==============================================================================
FROM python:3.10-slim

# print logs straight away instead of buffering them
ENV PYTHONUNBUFFERED=1

WORKDIR /app

# libraries first, so a code change doesn't reinstall them on every build
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY chat_screen.py .

# don't run the app as root
RUN useradd --create-home appuser
USER appuser

EXPOSE 8501

# headless: no email prompt, no attempt to open a browser inside the container
CMD ["streamlit", "run", "chat_screen.py", \
     "--server.port=8501", "--server.address=0.0.0.0", \
     "--server.headless=true", "--browser.gatherUsageStats=false"]
