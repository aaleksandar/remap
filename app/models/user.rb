class User < ApplicationRecord
  has_many :lists, dependent: :destroy
  has_many :places, through: :lists
  has_many :imports, dependent: :destroy

  # Encrypt sensitive OAuth tokens at rest
  encrypts :google_token
  encrypts :google_refresh_token

  validates :email, presence: true, uniqueness: true
  validates :username, presence: true, uniqueness: true,
            format: { with: /\A[a-z0-9_]+\z/, message: "only allows lowercase letters, numbers, and underscores" }
  validates :uid, presence: true
  validates :provider, presence: true

  def self.from_omniauth(auth)
    where(provider: auth.provider, uid: auth.uid).first_or_initialize.tap do |user|
      user.email = auth.info.email
      user.name = auth.info.name
      user.avatar_url = auth.info.image
      user.username ||= generate_username(auth.info.email)
      # Update OAuth tokens (handle potential decryption errors gracefully)
      begin
        user.google_token = auth.credentials.token
        user.google_refresh_token = auth.credentials.refresh_token if auth.credentials.refresh_token
      rescue ActiveRecord::Encryption::Errors::Decryption
        # If we can't decrypt old tokens, just overwrite them
        user.google_token = auth.credentials.token
        user.google_refresh_token = auth.credentials.refresh_token
      end
      user.save!
    end
  end

  def self.generate_username(email)
    base = email.split("@").first.downcase.gsub(/[^a-z0-9_]/, "")
    base = "user" if base.blank?
    username = base
    counter = 1
    while exists?(username: username)
      username = "#{base}#{counter}"
      counter += 1
    end
    username
  end

  def public_lists
    lists.where(public: true)
  end
end
