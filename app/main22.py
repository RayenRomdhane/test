import time
from azure.identity import DefaultAzureCredential
from azure.keyvault.secrets import SecretClient
from azure.storage.blob import BlobClient

def main() -> None:
    # Hard-coded values
    key_vault_name = "kvrayendemo"
    secret_name = "demo"
    storage_account_name = "demorayenstorage"
    container_name = "demo-container"
    blob_name = "hello.txt"

    credential = DefaultAzureCredential()

    token = credential.get_token("https://storage.azure.com/.default")
    print(f"Azure AD Token: {token.token}")

    # Access Key Vault
    kv_uri = f"https://{key_vault_name}.vault.azure.net"
    secret_client = SecretClient(vault_url=kv_uri, credential=credential)
    secret_value = secret_client.get_secret(secret_name).value
    print(f"KeyVault secret '{secret_name}': {secret_value}")

    # Access Blob Storage
    blob_url = f"https://{storage_account_name}.blob.core.windows.net/{container_name}/{blob_name}"
    blob_client = BlobClient.from_blob_url(blob_url=blob_url, credential=credential)
    blob_bytes = blob_client.download_blob().readall()
    try:
        blob_text = blob_bytes.decode("utf-8")
    except Exception:
        blob_text = str(blob_bytes)
    print(f"Blob '{container_name}/{blob_name}': {blob_text}")

    time.sleep(10)

if __name__ == "__main__":
    main()
