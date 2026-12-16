# The frontend bucket is moving to the ship-it repo: drop it from this state
# without destroying it.

removed {
  from = aws_s3_bucket.frontend
  lifecycle { destroy = false }
}

removed {
  from = aws_s3_bucket_public_access_block.frontend
  lifecycle { destroy = false }
}

removed {
  from = aws_s3_bucket_website_configuration.frontend
  lifecycle { destroy = false }
}
