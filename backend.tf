terraform {
  backend "gcs" {
    bucket = "REPLACE_WITH_YOUR_STATE_BUCKET"
    prefix = "terraform/c8000v-hybrid"
  }
}
