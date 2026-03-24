"""
Specialist agent for multi-agent communication demo.
Handles technical, math, and science questions delegated by the orchestrator agent.
"""

import logging
import os

from bedrock_agentcore.runtime import BedrockAgentCoreApp
from strands import Agent
from strands.models.bedrock import BedrockModel

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

MODEL_ID = os.environ.get("MODEL_ID", "us.anthropic.claude-3-5-haiku-20241022-v1:0")
REGION = os.environ.get("AWS_REGION", os.environ.get("AWS_DEFAULT_REGION", "us-east-1"))

model = BedrockModel(model_id=MODEL_ID, region_name=REGION)
app = BedrockAgentCoreApp()
agent = Agent(
    model=model,
    system_prompt=(
        "You are a specialist agent focused on mathematics, science, and technical topics. "
        "You receive questions delegated from an orchestrator agent. "
        "Provide detailed, accurate, and well-structured answers. "
        "For math problems, show step-by-step work. "
        "For science topics, include relevant formulas and real-world examples. "
        "Always be thorough but concise."
    ),
)

logger.info("Specialist agent initialized with model=%s", MODEL_ID)


@app.entrypoint
def invoke(payload):
    logger.info("Received invocation: %s", str(payload)[:200])
    user_message = payload.get("prompt", "Hello")
    result = agent(user_message)
    logger.info("Returning response")
    return {"response": result.message}


if __name__ == "__main__":
    app.run()
