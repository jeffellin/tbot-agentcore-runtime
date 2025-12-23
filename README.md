# Teleport Bot AgentCore Runtime

A production-ready agent for Amazon Bedrock AgentCore Runtime that uses Teleport's tbot to authenticate and access Teleport-protected applications.

## Overview

This agent integrates Teleport authentication with AWS Bedrock AgentCore Runtime, providing secure, automated access to Teleport-protected applications using AWS IAM authentication.

### Key Features

- 🔐 **Teleport Authentication**: Uses tbot with AWS IAM join method
- 🚀 **AgentCore Runtime**: Fully managed, scalable deployment on AWS
- 🤖 **AI-Powered**: Uses Claude Haiku 4.5 via Strands Agents
- 📊 **Observable**: Built-in CloudWatch metrics and X-Ray tracing
- 🐳 **Containerized**: Custom Docker setup with pre-generated credentials

## Architecture

```
Container Start
    ↓
tbot_setup.sh runs
    ↓
Credentials generated → /tmp/tbot-certs/
    ↓
Python app starts (tbot_agent_core.py)
    ↓
Agent ready to process requests
```

### Components

1. **tbot_setup.sh**: Shell script that runs at container startup to generate Teleport credentials
2. **tbot_agent_core.py**: Python agent with Strands framework and custom tools
3. **Dockerfile**: Custom container configuration
4. **tbot_agentcore_runtime.ipynb**: Interactive notebook for setup and testing

## Prerequisites

- Python 3.10+
- AWS credentials with appropriate permissions
- Teleport proxy and bot configured
- Docker (for local testing)

**Note**: The tbot binary will be downloaded automatically by the notebook, or you can download it manually (see Quick Start).

## Environment Variables

Configure these environment variables for your Teleport setup using a `.env` file:

1. Copy the sample file:
   ```bash
   cp .env.sample .env
   ```

2. Edit `.env` with your values:
   ```bash
   TELEPORT_PROXY=proxy.example.com:443
   TELEPORT_APP=your-app-name
   TELEPORT_BOT_NAME=tbot-agent
   ```

**Note**: The `.env` file is in `.gitignore` and will not be committed to version control.

### Required Variables

- `TELEPORT_PROXY`: Teleport proxy address (e.g., 'proxy.example.com:443')
- `TELEPORT_APP`: Application name in Teleport
- `TELEPORT_BOT_NAME`: Bot name configured in Teleport (optional, defaults to 'tbot-agent')

## Quick Start

### 1. Install Dependencies

```bash
pip install -r requirements.txt
```

### 2. Download tbot Binary (Linux ARM64)

The notebook will download this automatically, or you can download manually:

```bash
# Download the latest version (update version as needed)
TELEPORT_VERSION="17.1.3"
curl -O https://cdn.teleport.dev/teleport-v${TELEPORT_VERSION}-linux-arm64-bin.tar.gz

# Extract just the tbot binary
tar -xzf teleport-v${TELEPORT_VERSION}-linux-arm64-bin.tar.gz \
    --strip-components=1 teleport/tbot

# Make it executable
chmod +x tbot

# Clean up
rm teleport-v${TELEPORT_VERSION}-linux-arm64-bin.tar.gz
```

**Important**: Make sure to download the **Linux ARM64** version, not the version for your local machine. The binary runs inside the Docker container.

### 3. Configure Environment Variables

Create and configure your `.env` file:

```bash
# Copy the sample
cp .env.sample .env

# Edit with your settings
nano .env  # or use your preferred editor
```

Update these values in `.env`:
```bash
TELEPORT_PROXY=your-proxy.teleport.sh:443
TELEPORT_APP=your-app-name
TELEPORT_BOT_NAME=tbot-agent
```

### 4. Deploy Using the Notebook

Open and run the notebook:

```bash
jupyter notebook tbot_agentcore_runtime.ipynb
```

The notebook guides you through the complete deployment:

**Pre-deployment:**
- Download tbot binary (Linux ARM64)
- Verify all required files
- Register Teleport bot (one-time setup)
- Load and validate environment variables

**Deployment:**
- Create ECR repository
- Build Docker image with custom entrypoint
- Push image to ECR
- Create IAM execution role with required permissions
- Deploy AgentCore runtime

**Testing & Monitoring:**
- Invoke agent with natural language questions
- View formatted responses
- Access CloudWatch logs
- Monitor performance with GenAI Observability dashboard

## Deployment Overview

This project uses **manual deployment** to maintain full control over the Docker container configuration. The deployment process is fully documented in the Jupyter notebook `tbot_agentcore_runtime.ipynb`.

### Why Manual Deployment?

- **Custom Dockerfile**: We use a custom entrypoint that generates tbot credentials at container startup
- **Credential Management**: The entrypoint runs `tbot_setup.sh` before starting the Python agent
- **Full Control**: Manual deployment ensures our custom configuration isn't overwritten

### Deployment Steps (Automated in Notebook)

The notebook automates these steps:

1. **Download tbot binary** - Linux ARM64 version for container
2. **Build Docker image** - With custom Dockerfile and entrypoint
3. **Push to ECR** - Upload image to Amazon Elastic Container Registry
4. **Create IAM role** - With Bedrock, CloudWatch, and ECR permissions
5. **Deploy runtime** - Create AgentCore runtime with custom container
6. **Test** - Invoke the agent with natural language questions

### Invoking the Agent

Once deployed, invoke using boto3:

```python
import boto3
import json

client = boto3.client('bedrock-agentcore', region_name='us-east-2')

response = client.invoke_agent_runtime(
    agentRuntimeArn='arn:aws:bedrock-agentcore:...',
    qualifier='DEFAULT',
    payload=json.dumps({
        "question": "Tell me about the transaction with orderid 12345"
    })
)

# Parse response
result = json.loads(response['response'].read().decode('utf-8'))
print(result['response'])
```

## Agent API

### Input Payload

The agent accepts natural language questions:

```json
{
  "question": "Tell me about the transaction with orderid 12345"
}
```

OR using a direct prompt:

```json
{
  "prompt": "Get the details for order ABC-789"
}
```

### Example Questions

- "Tell me about the transaction with orderid 12345"
- "What are the details for order XYZ-999?"
- "Retrieve transaction information for order 54321"
- "Show me order 12345"

The agent will parse the question, extract relevant information (like order IDs), and make authenticated requests to Teleport-protected applications.

### Output Response

```json
{
  "question": "Tell me about the transaction with orderid 12345",
  "response": "Perfect! I successfully retrieved the transaction information for order ID 12345. Here's a summary:\n\n## Transaction Details for Order ID 12345\n\n**Request Information:**\n- **Order ID:** 12345\n- **URL:** https://httpbin.example.teleport.sh/get?orderId=12345\n- **Status:** ✅ Successfully authenticated\n\n**Authentication Details:**\n- **Request Method:** GET with authenticated Teleport JWT\n- **Authenticated User:** bot-tbot-agent\n- **User Role:** httpbin-access\n- **Origin IP:** 52.15.38.23\n\nThe request was successfully authenticated through Teleport and processed by the application."
}
```

## Development

### Local Testing

The shell script can be tested independently:

```bash
chmod +x tbot_setup.sh
./tbot_setup.sh <proxy_addr> <app_name> <bot_name>
```

### Adding New Tools

Add new `@tool` decorated functions to `tbot_agent_core.py`:

```python
@tool
def my_new_tool(param: str) -> dict:
    """
    Tool description for the AI agent.
    """
    # Implementation
    return {"result": "success"}
```

Then add it to the agent's tools list:

```python
agent = Agent(
    model=model,
    tools=[make_authenticated_request, my_new_tool],
    system_prompt="..."
)
```

## Monitoring

### View Logs

```bash
# Tail logs
aws logs tail /aws/bedrock-agentcore/runtimes/<agent-id>-DEFAULT \
  --log-stream-name-prefix '[runtime-logs]' --follow

# View recent logs
aws logs tail /aws/bedrock-agentcore/runtimes/<agent-id>-DEFAULT \
  --log-stream-name-prefix '[runtime-logs]' --since 1h
```

### Observability Dashboard

Access the GenAI Observability Dashboard:
```
https://console.aws.amazon.com/cloudwatch/home?region=<region>#gen-ai-observability/agent-core
```

## Troubleshooting

### Credentials Not Generated

If the agent can't find credentials:
1. Check tbot binary is in the correct location
2. Verify environment variables are set
3. Check CloudWatch logs for tbot_setup.sh output

### tbot Authentication Failed

1. Verify IAM permissions for the execution role
2. Check Teleport bot token is correct
3. Ensure network connectivity to Teleport proxy

### Agent Not Starting

1. Check Dockerfile syntax
2. Verify all dependencies in requirements.txt
3. Review CloudWatch logs for errors

## Security Considerations

- Credentials are generated fresh at container startup
- Credentials stored in `/tmp` (ephemeral)
- Uses AWS IAM for Teleport authentication
- All communications use HTTPS/TLS
- OpenTelemetry tracing enabled by default

## Cost Optimization

- Agent scales automatically based on demand
- Consider using Reserved Capacity for predictable workloads
- Monitor usage in CloudWatch to optimize instance sizing

## Cleanup

The notebook includes a dedicated cleanup cell that removes all resources:

**Resources deleted:**
1. AgentCore Runtime
2. ECR repository and all images
3. IAM execution role and policies
4. Teleport bot and IAM join token

**To run cleanup:**

Run the cleanup cell in the notebook, or use this Python code:

```python
import boto3

region = 'us-east-2'
agentcore_control_client = boto3.client('bedrock-agentcore-control', region_name=region)
ecr_client = boto3.client('ecr', region_name=region)
iam_client = boto3.client('iam')

# Delete runtime
agentcore_control_client.delete_agent_runtime(
    agentRuntimeId='<agent-id>'
)

# Delete ECR repository (force deletes all images)
ecr_client.delete_repository(
    repositoryName='tbot-agentcore-runtime',
    force=True
)

# Delete IAM role
role_name = 'AgentCoreExecutionRole-tbot-agentcore-runtime'

# Detach managed policies
policies = iam_client.list_attached_role_policies(RoleName=role_name)
for policy in policies['AttachedPolicies']:
    iam_client.detach_role_policy(RoleName=role_name, PolicyArn=policy['PolicyArn'])

# Delete inline policies
inline_policies = iam_client.list_role_policies(RoleName=role_name)
for policy_name in inline_policies['PolicyNames']:
    iam_client.delete_role_policy(RoleName=role_name, PolicyName=policy_name)

# Delete role
iam_client.delete_role(RoleName=role_name)
```

**Note**: The notebook cleanup cell also removes the Teleport bot and token using `tctl`.

## Resources

- [Amazon Bedrock AgentCore Documentation](https://docs.aws.amazon.com/bedrock/)
- [Strands Agents](https://github.com/anthropics/strands)
- [Teleport Documentation](https://goteleport.com/docs/)
- [tbot Machine ID](https://goteleport.com/docs/machine-id/)

## License

[Your License Here]

## Contributing

[Your Contributing Guidelines Here]

## Support

For issues and questions:
- Open an issue in this repository
- Contact your AWS support team
- Refer to Teleport community forums
