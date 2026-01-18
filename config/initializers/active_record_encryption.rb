# Active Record Encryption Configuration
#
# Keys are auto-generated on first production boot and stored in storage/.
# Development/test use hardcoded keys for convenience.

ENCRYPTION_KEYS_FILE = Rails.root.join("storage", "encryption_keys.yml")

def load_or_generate_encryption_keys
  if ENCRYPTION_KEYS_FILE.exist?
    YAML.load_file(ENCRYPTION_KEYS_FILE)
  else
    keys = {
      "primary_key" => SecureRandom.alphanumeric(32),
      "deterministic_key" => SecureRandom.alphanumeric(32),
      "key_derivation_salt" => SecureRandom.alphanumeric(32)
    }
    # Ensure storage directory exists
    FileUtils.mkdir_p(ENCRYPTION_KEYS_FILE.dirname)
    File.write(ENCRYPTION_KEYS_FILE, keys.to_yaml)
    Rails.logger.info "Generated new encryption keys at #{ENCRYPTION_KEYS_FILE}"
    keys
  end
end

Rails.application.configure do
  if Rails.env.local?
    # Development/test use fixed keys (not secure, but convenient)
    config.active_record.encryption.primary_key = "dev_primary_key_32_bytes_long!!"
    config.active_record.encryption.deterministic_key = "dev_deterministic_key_32_bytes!"
    config.active_record.encryption.key_derivation_salt = "dev_key_derivation_salt_value!!"
  elsif ENV["SECRET_KEY_BASE_DUMMY"]
    # Docker build phase - use dummy keys for asset precompilation
    config.active_record.encryption.primary_key = "dummy_key_for_asset_precompile!!"
    config.active_record.encryption.deterministic_key = "dummy_deterministic_key_build!!"
    config.active_record.encryption.key_derivation_salt = "dummy_salt_for_asset_precompile"
  else
    # Production: auto-generate keys on first boot, persist in storage/
    keys = load_or_generate_encryption_keys
    config.active_record.encryption.primary_key = keys["primary_key"]
    config.active_record.encryption.deterministic_key = keys["deterministic_key"]
    config.active_record.encryption.key_derivation_salt = keys["key_derivation_salt"]
  end
end
