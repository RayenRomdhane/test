import time
from azure.identity import DefaultAzureCredential
from azure.keyvault.secrets import SecretClient
from azure.storage.blob import BlobClient


def main() -> None:
    # Hard-coded values
    secret_name = "demo"
    container_name = "demo-container"
    blob_name = "hello.txt"

    credential = DefaultAzureCredential()

    token = credential.get_token("https://storage.azure.com/.default")
    print(f"Azure AD Token: {token.token}")

    # Simulated Key Vault access
    secret_value = "Hello From KeyVault!"
    print(f"KeyVault secret '{secret_name}': {secret_value}")

    # Simulated Blob Storage access
    blob_text = "Hello From Blob!"
    print(f"Blob '{container_name}/{blob_name}': {blob_text}")

    time.sleep(100)

if __name__ == "__main__":
    main()
