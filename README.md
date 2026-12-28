# Shop Helpdesk Bot on AWS

A chatbot that answers customer questions using only the shop's own policy, and shows the rule behind each answer. If the policy doesn't cover a question, the bot says so and gives the support email instead of guessing.

It runs on AWS in private containers, and one Terraform project builds and removes everything.

![Chat screen answering customer questions](docs/chat-screen.png)

| Customer asks | Bot answers |
|---|---|
| Can I pay cash for an 8000 rupee order? | No, cash on delivery is available for orders up to 5000 rupees. |
| My mixer stopped working after 10 days. Can I return it? | Yes, you can return the mixer within 15 days as it is defective. |
| How are you? | Sorry, I don't have that information in our policy. Please contact support. |

## How a question gets answered

```mermaid
flowchart TD
    A(["Customer asks a question"]) --> B{"1 to 300<br/>characters?"}
    B -- No --> X["Ask for a<br/>shorter question"]
    B -- Yes --> C["Turn the question into numbers<br/><b>Titan Embeddings</b>"]
    C --> D[("Find the 3 closest policy sections<br/><b>PostgreSQL + pgvector</b>")]
    D --> E{"Close enough<br/>match?"}
    E -- Yes --> F["Write a short answer from<br/>those sections only<br/><b>Amazon Nova Pro</b>"]
    F --> G{"Do the numbers<br/>match the policy?"}
    G -- Yes --> H(["Answer + the policy rule it came from"])
    E -- No --> N["Say it is not in the policy,<br/>give the support email"]
    F -- "Topic not covered" --> N
    G -- No --> N

    classDef person fill:#dbeafe,stroke:#2563eb,color:#111827
    classDef work fill:#f3f4f6,stroke:#6b7280,color:#111827
    classDef ai fill:#ede9fe,stroke:#7c3aed,color:#111827
    classDef data fill:#dcfce7,stroke:#16a34a,color:#111827
    classDef check fill:#fef3c7,stroke:#d97706,color:#111827
    classDef stop fill:#fee2e2,stroke:#dc2626,color:#111827
    class A,H person
    class C,F ai
    class D data
    class B,E,G check
    class X,N stop
```

The last check compares each number in the answer (days, rupees) with the policy sections and the question. If a number appears in neither, the customer never sees that answer.

## What runs on AWS

```mermaid
flowchart TD
    U(["Customer's browser"]) --> ALB

    subgraph VPC["Private network (VPC), 2 zones"]
        subgraph PUB["Public subnets&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;"]
            ALB["<b>Load balancer</b><br/>the only way in"]
            NAT["<b>NAT gateway</b><br/>the only way out"]
        end
        subgraph PRI["Private subnets, no public addresses"]
            CHAT["<b>Chat screen</b> x 2<br/>Streamlit on ECS Fargate"]
            API["<b>Bot API</b> x 2<br/>FastAPI on ECS Fargate"]
            DB[("<b>RDS PostgreSQL</b><br/>policy text + vectors")]
        end
    end

    ALB --> CHAT --> API --> DB
    API --> NAT --> BR["<b>Amazon Bedrock</b><br/>Titan + Nova Pro"]

    classDef person fill:#dbeafe,stroke:#2563eb,color:#111827
    classDef net fill:#ffedd5,stroke:#ea580c,color:#111827
    classDef app fill:#f3f4f6,stroke:#6b7280,color:#111827
    classDef data fill:#dcfce7,stroke:#16a34a,color:#111827
    classDef ai fill:#ede9fe,stroke:#7c3aed,color:#111827
    class U person
    class ALB,NAT net
    class CHAT,API app
    class DB data
    class BR ai
```

| Service | Job |
|---|---|
| Load balancer | Sends each visitor to a healthy chat screen |
| ECS Fargate | Runs the containers, with no servers to look after |
| RDS PostgreSQL + pgvector | Stores the policy and searches it by meaning |
| Amazon Bedrock | Titan turns text into vectors, Nova Pro writes the answers |
| S3 | Holds the policy file |
| Secrets Manager | Holds the database password |
| ECR | Stores the container images |
| CloudWatch | Keeps container logs for 7 days |

## How the policy gets into the database

```mermaid
flowchart LR
    P["shop_policy.txt"] --> S[("S3")]
    S --> L["Loader container<br/>splits it into sections"]
    L --> T["Titan turns each<br/>section into a vector"]
    T --> D[("RDS PostgreSQL")]

    classDef work fill:#f3f4f6,stroke:#6b7280,color:#111827
    classDef ai fill:#ede9fe,stroke:#7c3aed,color:#111827
    classDef data fill:#dcfce7,stroke:#16a34a,color:#111827
    class P,L work
    class T ai
    class S,D data
```

The loader runs once during deployment, then stops.

**To use it for another shop,** replace the text in `app/shop-api/shop_policy.txt`, with a blank line between sections. Then run `terraform apply` in `20-data` and `30-app`. The loader sees the new file and reloads the database. The support email and the example questions are set in `rag_api.py` and `chat_screen.py`.

## Security

- The containers and the database have no public address.
- Each layer accepts traffic only from the layer in front of it: load balancer, chat screen, API, database.
- AWS creates the database password and keeps it in Secrets Manager. It is never in the code.
- The database storage is encrypted, and the S3 bucket blocks public access.
- The API can call only the two AI models it uses and read only the policy file.
- By default, the site opens only from the network that deployed it.

## Project layout

```text
app/
  shop-api/             bot API and policy loader
  shop-chat/            chat screen
  docker-compose.yml    runs everything on one machine
  push_images.py        builds the images and sends them to ECR
terraform/
  live/                 the folders you run, in number order
    00-network          VPC, subnets, firewalls
    10-ecr              image storage
    20-data             database, password, policy bucket
    30-app              load balancer, NAT, containers
  modules/              reusable building blocks used by live/
iam/                    permissions needed to deploy
setup/                  install scripts and a Bedrock check
```

## Try it on your own machine

You need Docker and an AWS account that can call Bedrock (set up with `aws configure`).

```bash
cd app

# pick any password for the local test database
read -rsp "DB password: " DB_PASSWORD; export DB_PASSWORD; echo

# start the database, loader, API and chat screen
docker compose up --build
```

Open http://localhost:8501 for the chat, or http://localhost:8000/docs for the API.

## Deploy to AWS

```mermaid
flowchart LR
    A["<b>1</b><br/>00-network"] --> B["<b>2</b><br/>10-ecr"] --> C["<b>3</b><br/>push images"] --> D["<b>4</b><br/>20-data"] --> E["<b>5</b><br/>30-app"] --> F(["Website link"])

    classDef step fill:#ffedd5,stroke:#ea580c,color:#111827
    classDef done fill:#dcfce7,stroke:#16a34a,color:#111827
    class A,B,C,D,E step
    class F done
```

You need Terraform, the AWS CLI, Docker, and Python 3 with `boto3`. The AWS user needs the permissions in `iam/shopdesk-developer.json`. To check that the AI models answer on your account, run `python3 setup/bedrock_test_check.py`.

Run these from the project folder. Terraform shows its plan and waits for a `yes` each time.

```bash
# 1. network and firewalls
(cd terraform/live/00-network && terraform init && terraform apply)

# 2. image storage
(cd terraform/live/10-ecr && terraform init && terraform apply)

# 3. build both images and upload them
(cd app && python3 push_images.py 2.0)

# 4. database, password and policy file (about 8 minutes)
(cd terraform/live/20-data && terraform init && terraform apply)

# 5. load balancer and containers (about 9 minutes)
(cd terraform/live/30-app && terraform init && terraform apply)
```

The last step prints `site_url`. Open it in a browser.

### Remove it

The app and database cost roughly 0.20 US dollars an hour while they run (an estimate, without Bedrock usage), so remove them when you are done. Deleting the database is permanent, but the next deployment loads the policy again.

```bash
(cd terraform/live/30-app && terraform destroy)
(cd terraform/live/20-data && terraform destroy)
```

The network is free to keep, and the images cost a few cents a month.

## Settings

| Setting | Folder | Default | What it does |
|---|---|---|---|
| `open_to_world` | `00-network` | `false` | `true` lets anyone open the site |
| `multi_az` | `20-data` | `false` | `true` adds a standby database in a second zone |
| `deletion_protection` | `20-data` | `false` | `true` stops the database being deleted by mistake |
| `copies` | `30-app` | `2` | Copies of each container |
| `chat_model` | `30-app` | Nova Pro | Bedrock model that writes the answers |
| `certificate_arn` | `30-app` | empty | Add a certificate to turn on HTTPS |

Example: `terraform apply -var copies=3`

## Before real customers use it

This setup is sized for a demo. For a live shop, I would also:

- turn on HTTPS with the shop's own domain
- turn on the standby database and deletion protection
- add alarms, and add containers automatically at busy times
- keep the Terraform state in S3 so a team can share it
- restart the API automatically when AWS changes the database password

## Author

**Ali Naveed**, database and cloud engineer. Built with Python, FastAPI, Streamlit, PostgreSQL, Amazon Bedrock, Docker and Terraform.
