# Backend distant S3 : état chiffré, versionné, verrouillé (fichier .tflock natif).
# Le nom du bucket (unique, suffixé par l'ID de compte) est fourni à l'init :
#   terraform init -backend-config="bucket=cloud5-tfstate-<ACCOUNT_ID>"
# (voir scripts/tf.sh et le pipeline), ce qui évite de figer l'ID du compte dans Git.
terraform {
  backend "s3" {
    key          = "prod/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
