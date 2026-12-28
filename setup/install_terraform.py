# ==============================================================================
# File       : install_terraform.py
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : Install Terraform on Ubuntu (WSL) from the official HashiCorp apt
#              repository so AWS resources can be built and destroyed from code.
# Tech Stack : Python 3.10, apt, HashiCorp Terraform
# Needs      : Ubuntu 22.04 on WSL, sudo rights, internet access
# Run        : python install_terraform.py
# ==============================================================================
import subprocess
import sys

KEYRING = "/usr/share/keyrings/hashicorp-archive-keyring.gpg"
REPO_FILE = "/etc/apt/sources.list.d/hashicorp.list"


def run(cmd):
    # run one shell command, stop the script if it fails
    print(f"\n$ {cmd}")
    result = subprocess.run(cmd, shell=True)
    if result.returncode != 0:
        sys.exit(f"Command failed: {cmd}")


def capture(cmd):
    # run a command and hand back what it printed
    result = subprocess.run(cmd, shell=True, capture_output=True, text=True)
    return result.stdout.strip()


def main():
    # add the HashiCorp repo, install terraform, show the version
    run("sudo apt-get update")
    run("sudo apt-get install -y gnupg curl lsb-release")
    run(f"curl -fsSL https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor --yes -o {KEYRING}")

    codename = capture("lsb_release -cs")
    arch = capture("dpkg --print-architecture")
    repo_line = f"deb [arch={arch} signed-by={KEYRING}] https://apt.releases.hashicorp.com {codename} main"
    run(f"echo '{repo_line}' | sudo tee {REPO_FILE}")

    run("sudo apt-get update")
    run("sudo apt-get install -y terraform")
    run("terraform version")


if __name__ == "__main__":
    main()
