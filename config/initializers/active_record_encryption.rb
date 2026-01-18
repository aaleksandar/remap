# Active Record Encryption Configuration
#
# Setup (one-time):
#   1. Run: bin/rails db:encryption:init
#   2. Run: bin/rails credentials:edit
#   3. Paste the output from step 1
#
# Development/test use hardcoded keys for convenience.
# Production reads from Rails credentials.

Rails.application.configure do
  if Rails.env.local?
    # Development/test use fixed keys (not secure, but convenient)
    config.active_record.encryption.primary_key = "dev_primary_key_32_bytes_long!!"
    config.active_record.encryption.deterministic_key = "dev_deterministic_key_32_bytes!"
    config.active_record.encryption.key_derivation_salt = "dev_key_derivation_salt_value!!"
  else
    # Production uses Rails credentials
    config.active_record.encryption.primary_key = Rails.application.credentials.active_record_encryption[:primary_key]
    config.active_record.encryption.deterministic_key = Rails.application.credentials.active_record_encryption[:deterministic_key]
    config.active_record.encryption.key_derivation_salt = Rails.application.credentials.active_record_encryption[:key_derivation_salt]
  end
end
