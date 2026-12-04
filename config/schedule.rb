# frozen_string_literal: true

# Cron runs jobs in a non-interactive login shell, which does not load rbenv (it is
# initialized in ~/.bashrc), so `bundle` is not found and no task runs. Running
# through `rbenv exec` uses the app's Ruby and loads .rbenv-vars (e.g. QUEUE_ADAPTER,
# without which enqueued jobs never reach Sidekiq).
set :bundle_command, "~/.rbenv/bin/rbenv exec bundle exec"

every 1.day, at: "1:00 am", roles: [:worker] do
  rake "decidim_proposals:upgrade:remove_valuator_orphan_records"
end

# Generates the open data files in its own process instead of Sidekiq (see the task)
every 1.day, at: "2:00 am", roles: [:worker] do
  rake "decidim_barcelona:open_data:export"
end

every 1.day, at: "7:00 am", roles: [:worker] do
  rake "decidim_initiatives:check_validating"
end

every 1.day, at: "7:30 am", roles: [:worker] do
  rake "decidim_initiatives:check_published"
end

every 1.day, at: "8:00 am", roles: [:worker] do
  rake "decidim_initiatives:notify_progress"
end
