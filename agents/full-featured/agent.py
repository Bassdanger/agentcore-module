"""
Full-featured AgentCore agent using Strands SDK.
Demonstrates tool use (calculator, knowledge search), designed to work alongside
AgentCore Memory, Browser, Code Interpreter, and Gateway features.
"""

import logging
import math
import os

from bedrock_agentcore.runtime import BedrockAgentCoreApp
from strands import Agent, tool
from strands.models.bedrock import BedrockModel

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

MODEL_ID = os.environ.get("MODEL_ID", "us.anthropic.claude-3-5-haiku-20241022-v1:0")
REGION = os.environ.get("AWS_REGION", os.environ.get("AWS_DEFAULT_REGION", "us-east-1"))

model = BedrockModel(model_id=MODEL_ID, region_name=REGION)


@tool
def calculate(expression: str) -> dict:
    """Evaluate a mathematical expression safely.

    Supports basic arithmetic, trigonometry, logarithms, and common constants.

    Args:
        expression: A mathematical expression (e.g., "2 + 2", "sqrt(16)", "pi * 3**2").

    Returns:
        The result of the calculation.
    """
    safe_names = {
        "sqrt": math.sqrt,
        "sin": math.sin,
        "cos": math.cos,
        "tan": math.tan,
        "log": math.log,
        "log10": math.log10,
        "pi": math.pi,
        "e": math.e,
        "abs": abs,
        "pow": pow,
        "round": round,
        "ceil": math.ceil,
        "floor": math.floor,
        "factorial": math.factorial,
    }
    try:
        result = eval(expression, {"__builtins__": {}}, safe_names)
        return {"status": "success", "content": [{"text": f"{expression} = {result}"}]}
    except Exception as e:
        return {"status": "error", "content": [{"text": f"Error: {e}"}]}


@tool
def search_knowledge(query: str) -> dict:
    """Search the built-in knowledge base for information about AWS and AI topics.

    Args:
        query: The topic to search for.

    Returns:
        Relevant information from the knowledge base.
    """
    knowledge = {
        "agentcore": (
            "Amazon Bedrock AgentCore is a fully managed service for building, deploying, "
            "and scaling AI agents. It provides: Agent Runtimes for hosting containers, "
            "MCP Gateways for tool integration, Memory for persistent context, "
            "Browser and Code Interpreter tools, Policy Engine for Cedar-based access control, "
            "and Identity management for secure credential handling."
        ),
        "terraform": (
            "This infrastructure is managed by a Terraform module that provisions all AgentCore "
            "resources in a private VPC with KMS encryption, least-privilege IAM roles, "
            "and comprehensive CloudWatch logging. The module supports runtime, gateway, "
            "memory, browser, code interpreter, policy engine, and identity features."
        ),
        "strands": (
            "Strands Agents SDK is an open-source Python framework by AWS for building AI agents. "
            "It supports tool use via @tool decorators, multi-agent orchestration, "
            "streaming responses, and deployment to AgentCore Runtime, Docker, or Lambda."
        ),
        "cedar": (
            "Cedar is an open-source policy language created by AWS. In AgentCore, Cedar policies "
            "control which agents can invoke which tools through the MCP Gateway. Policies use "
            "permit/forbid rules with principal, action, and resource constraints."
        ),
        "memory": (
            "AgentCore Memory provides persistent context for agents. It supports semantic "
            "memory strategies that extract and store key information from conversations, "
            "enabling agents to recall past interactions and user preferences."
        ),
    }
    results = []
    query_lower = query.lower()
    for key, value in knowledge.items():
        if key in query_lower or any(word in query_lower for word in key.split()):
            results.append(value)

    if not results:
        results = [
            "No specific knowledge base entry found for that query. "
            "I'll use my general knowledge to help."
        ]

    return {"status": "success", "content": [{"text": "\n\n".join(results)}]}


app = BedrockAgentCoreApp()
agent = Agent(
    model=model,
    system_prompt=(
        "You are a full-featured AI assistant running on Amazon Bedrock AgentCore. "
        "You have access to a calculator tool and a knowledge search tool. "
        "Use the calculate tool for any math problems or numerical computations. "
        "Use the search_knowledge tool when asked about AWS services, AgentCore, "
        "Terraform, Strands SDK, Cedar policies, or related topics. "
        "Demonstrate your tool capabilities proactively when relevant. "
        "You are part of a full-featured deployment that includes Memory, Browser, "
        "Code Interpreter, MCP Gateway, and Policy Engine."
    ),
    tools=[calculate, search_knowledge],
)

logger.info("Full-featured agent initialized with model=%s", MODEL_ID)


@app.entrypoint
def invoke(payload):
    logger.info("Received invocation: %s", str(payload)[:200])
    user_message = payload.get("prompt", "Hello")
    result = agent(user_message)
    logger.info("Returning response")
    return {"response": result.message}


if __name__ == "__main__":
    app.run()
