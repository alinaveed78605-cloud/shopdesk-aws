# ==============================================================================
# File       : install_aws_cli.py
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : One-shot install of AWS CLI v2 on a WSL Ubuntu box, so images can
#              be pushed to ECR and Bedrock can be called from the terminal.
# Tech Stack : Python 3.10, AWS CLI v2, apt
# Needs      : WSL Ubuntu (x86_64), sudo rights, internet access
# Run        : python install_aws_cli.py
# ==============================================================================
import subprocess
import sys

ZIP_URL = "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip"
ZIP_PATH = "/tmp/awscliv2.zip"
UNZIP_DIR = "/tmp/awscliv2"


def run(cmd):
    # run a command, show it, and stop the script if it fails
    print(f"\n>>> {' '.join(cmd)}")
    result = subprocess.run(cmd)
    if result.returncode != 0:
        print(f"FAILED (exit code {result.returncode}). Stopping.")
        sys.exit(1)


# unzip is needed to unpack the installer
run(["sudo", "apt-get", "update"])
run(["sudo", "apt-get", "install", "-y", "unzip", "curl"])

# download and unpack the official installer
run(["curl", "-fsSL", ZIP_URL, "-o", ZIP_PATH])
run(["rm", "-rf", UNZIP_DIR])
run(["unzip", "-q", ZIP_PATH, "-d", UNZIP_DIR])

# --update makes the script safe to run again later
run(["sudo", f"{UNZIP_DIR}/aws/install", "--update"])

# clean up and confirm
run(["rm", "-rf", ZIP_PATH, UNZIP_DIR])
run(["aws", "--version"])

print("\nAWS CLI installed. Next: aws configure")
