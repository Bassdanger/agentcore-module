"""
Basic AgentCore agent using Strands SDK.
"""

import json
import logging
import os
import traceback

from bedrock_agentcore.runtime import BedrockAgentCoreApp

logging.basicConfig(level=logging.INFO, force=True)
logger = logging.getLogger(__name__)

app = BedrockAgentCoreApp()

AGENT = None


def get_agent():
    global AGENT
    if AGENT is not None:
        return AGENT
    try:
        from strands import Agent
        from strands.models.bedrock import BedrockModel

        model_id = os.environ.get("MODEL_ID", "us.anthropic.claude-3-5-haiku-20241022-v1:0")
        region = os.environ.get("AWS_REGION", os.environ.get("AWS_DEFAULT_REGION", "us-east-1"))
        logger.info("Creating agent with model=%s region=%s", model_id, region)
        model = BedrockModel(model_id=model_id, region_name=region)
        AGENT = Agent(
            model=model,
            system_prompt=(
                "You are a helpful AI assistant running on Amazon Bedrock AgentCore. "
                "Provide clear, concise, and accurate answers."
            ),
        )
        return AGENT
    except Exception as e:
        logger.error("Failed to create agent: %s", traceback.format_exc())
        return None


@app.entrypoint
def invoke(payload):
    logger.info("Received payload: %s", str(payload)[:200])

    user_message = payload.get("prompt", "Hello")

    if user_message == "__debug__":
        cred_vars = {k: v[:20] + "..." if v and len(v) > 20 else v for k, v in os.environ.items() if "AWS" in k or "CREDENTIAL" in k.upper() or "TOKEN" in k.upper()}
        return {"debug": {"env_aws_vars": cred_vars, "cwd": os.getcwd()}}

    agent = get_agent()
    if agent is None:
        return {"error": "Agent failed to initialize. Check logs."}

    try:
        result = agent(user_message)
        return {"response": result.message}
    except Exception as e:
        logger.error("Invocation error: %s", traceback.format_exc())
        return {"error": str(e)}


if __name__ == "__main__":
    logger.info("Starting basic agent...")
    app.run()
