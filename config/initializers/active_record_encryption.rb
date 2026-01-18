# Active Record Encryption Configuration
#
# IMPORTANT: In production, you MUST set these environment variables:
#   ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY
#   ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY
#   ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT
#
# Generate keys with: bin/rails db:encryption:init
#
# Or add to credentials:
#   bin/rails credentials:edit
#   active_record_encryption:
#     primary_key: <generated_key>
#     deterministic_key: <generated_key>
#     key_derivation_salt: <generated_salt>

# Development-only fallback keys (DO NOT use in production!)
DEV_ENCRYPTION_PRIMARY_KEY = "dev_primary_key_32_bytes_long!!".freeze
DEV_ENCRYPTION_DETERMINISTIC_KEY = "dev_deterministic_key_32_bytes!".freeze
DEV_ENCRYPTION_KEY_DERIVATION_SALT = "dev_key_derivation_salt_value!!".freeze

Rails.application.configure do
  if Rails.env.production?
    # Production requires explicit configuration
    config.active_record.encryption.primary_key = ENV.fetch("ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY") {
      Rails.application.credentials.dig(:active_record_encryption, :primary_key) ||
        raise("Missing ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY")
    }
    config.active_record.encryption.deterministic_key = ENV.fetch("ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY") {
      Rails.application.credentials.dig(:active_record_encryption, :deterministic_key) ||
        raise("Missing ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY")
    }
    config.active_record.encryption.key_derivation_salt = ENV.fetch("ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT") {
      Rails.application.credentials.dig(:active_record_encryption, :key_derivation_salt) ||
        raise("Missing ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT")
    }
  else
    # Development/test use fallback keys
    config.active_record.encryption.primary_key = ENV["ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY"] || DEV_ENCRYPTION_PRIMARY_KEY
    config.active_record.encryption.deterministic_key = ENV["ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY"] || DEV_ENCRYPTION_DETERMINISTIC_KEY
    config.active_record.encryption.key_derivation_salt = ENV["ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT"] || DEV_ENCRYPTION_KEY_DERIVATION_SALT
  end
end
