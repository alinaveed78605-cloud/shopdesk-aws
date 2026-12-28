# ==============================================================================
# File       : Dockerfile
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : Image for the shop helpdesk API. The same image also runs
#              load_policy.py to fill the database.
# Tech Stack : Docker, Python 3.10 slim, FastAPI, uvicorn
# Needs      : common.py, load_policy.py, rag_api.py, shop_policy.txt and
#              requirements.txt in this folder
# Run        : docker build -t shop-api:2.0 .
# ==============================================================================
FROM python:3.10-slim

# print logs straight away instead of buffering them
ENV PYTHONUNBUFFERED=1

WORKDIR /app

# libraries first, so a code change doesn't reinstall them on every build
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY common.py load_policy.py rag_api.py shop_policy.txt ./

# don't run the app as root
RUN useradd --create-home appuser
USER appuser

EXPOSE 8000
CMD ["uvicorn", "rag_api:app", "--host", "0.0.0.0", "--port", "8000"]
