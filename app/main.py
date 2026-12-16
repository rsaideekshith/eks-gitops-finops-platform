from fastapi import FastAPI
import os

app = FastAPI(title="Enterprise EKS Platform Demo Service")

@app.get("/")
def root():
    return {
        "service": "eks-gitops-finops-demo",
        "region": os.getenv("AWS_REGION", "ap-southeast-2"),
        "status": "running-on-karpenter-spot"
    }

@app.get("/health")
def health():
    return {"status": "healthy"}
