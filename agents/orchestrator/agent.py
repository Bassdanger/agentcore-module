"""
Orchestrator agent for multi-agent communication demo.
Receives user queries and delegates technical questions to a specialist agent
via AgentCore's invoke_agent_runtime API, demonstrating agent-to-agent communication.
"""

import json
import logging
import os
import uuid

import boto3
from bedrock_agentcore.runtime import BedrockAgentCoreApp
from strands import Agent, tool
from strands.models.bedrock import BedrockModel

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

MODEL_ID = os.environ.get("MODEL_ID", "us.anthropic.claude-3-5-haiku-20241022-v1:0")
SPECIALIST_RUNTIME_ARN = os.environ.get("SPECIALIST_RUNTIME_ARN", "")
REGION = os.environ.get("AWS_REGION", os.environ.get("AWS_DEFAULT_REGION", "us-east-1"))

model = BedrockModel(model_id=MODEL_ID, region_name=REGION)
agentcore_client = boto3.client("bedrock-agentcore", region_name=REGION)

logger.info(
    "Orchestrator agent initialized model=%s specialist=%s",
    MODEL_ID,
    SPECIALIST_RUNTIME_ARN[:50] if SPECIALIST_RUNTIME_ARN else "NOT SET",
)


@tool
def ask_specialist(question: str) -> dict:
    """Delegate a technical, math, or science question to the specialist agent.

    Use this tool when the user asks about mathematics, physics, chemistry,
    engineering, or any technical domain that benefits from expert analysis.

    Args:
        question: The technical question to send to the specialist agent.

    Returns:
        The specialist agent's response with detailed technical analysis.
    """
    if not SPECIALIST_RUNTIME_ARN:
        return {
            "status": "error",
            "content": [{"text": "Specialist agent not configured. Set SPECIALIST_RUNTIME_ARN."}],
        }

    session_id = f"orch-to-spec-{uuid.uuid4().hex[:25]}"
    req_payload = json.dumps({"prompt": question}).encode()

    logger.info("Delegating to specialist: %s", question[:100])

    try:
        response = agentcore_client.invoke_agent_runtime(
            agentRuntimeArn=SPECIALIST_RUNTIME_ARN,
            runtimeSessionId=session_id,
            payload=req_payload,
        )

        response_body = response["response"].read().decode()
        try:
            data = json.loads(response_body)
            answer = data.get("response", response_body)
        except json.JSONDecodeError:
            answer = response_body

        logger.info("Specialist returned: %s", str(answer)[:200])
        return {"status": "success", "content": [{"text": f"Specialist response: {answer}"}]}
    except Exception as e:
        error_msg = f"{type(e).__name__}: {e}"
        logger.error("Failed to invoke specialist: %s", error_msg)
        return {"status": "error", "content": [{"text": f"Delegation failed: {error_msg}"}]}


app = BedrockAgentCoreApp()
agent = Agent(
    model=model,
    system_prompt=(
        "You are an orchestrator agent that coordinates tasks between specialized agents. "
        "When a user asks a technical, math, or science question, ALWAYS delegate it to "
        "the specialist agent using the ask_specialist tool. For general conversation "
        "(greetings, small talk, questions about yourself), answer directly. "
        "When relaying the specialist's response, present it clearly and add any "
        "helpful context or summary."
    ),
    tools=[ask_specialist],
)


@app.entrypoint
def invoke(payload):
    logger.info("Received invocation: %s", str(payload)[:200])
    user_message = payload.get("prompt", "Hello")

    if user_message == "__debug_delegate__":
        try:
            sid = f"debug-delegate-{uuid.uuid4().hex[:25]}"
            resp = agentcore_client.invoke_agent_runtime(
                agentRuntimeArn=SPECIALIST_RUNTIME_ARN,
                runtimeSessionId=sid,
                payload=json.dumps({"prompt": "say hello"}).encode(),
            )
            body = resp["response"].read().decode()
            return {"debug": "success", "specialist_response": body}
        except Exception as e:
            import traceback
            return {"debug": "error", "error": str(e), "traceback": traceback.format_exc()}

    result = agent(user_message)
    logger.info("Returning response")
    return {"response": result.message}


if __name__ == "__main__":
    app.run()
