namespace :admin do
  desc "Make a user an admin by username or email"
  task :promote, [:identifier] => :environment do |_, args|
    identifier = args[:identifier]

    if identifier.blank?
      puts "Usage: rails admin:promote[username_or_email]"
      exit 1
    end

    user = User.find_by(username: identifier) || User.find_by(email: identifier)

    if user.nil?
      puts "User not found: #{identifier}"
      exit 1
    end

    if user.admin?
      puts "#{user.username} is already an admin"
    else
      user.update!(admin: true)
      puts "#{user.username} is now an admin"
    end
  end

  desc "Remove admin privileges from a user"
  task :demote, [:identifier] => :environment do |_, args|
    identifier = args[:identifier]

    if identifier.blank?
      puts "Usage: rails admin:demote[username_or_email]"
      exit 1
    end

    user = User.find_by(username: identifier) || User.find_by(email: identifier)

    if user.nil?
      puts "User not found: #{identifier}"
      exit 1
    end

    if user.admin?
      user.update!(admin: false)
      puts "#{user.username} is no longer an admin"
    else
      puts "#{user.username} is not an admin"
    end
  end

  desc "List all admin users"
  task list: :environment do
    admins = User.where(admin: true)
    if admins.any?
      puts "Admin users:"
      admins.each { |u| puts "  - #{u.username} (#{u.email})" }
    else
      puts "No admin users found"
    end
  end
end
