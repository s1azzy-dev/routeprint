Rails.application.configure do
  config.content_security_policy do |policy|
    tiles = "https://tiles.openfreemap.org"
    policy.default_src :self
    policy.base_uri :self
    policy.form_action :self
    policy.frame_ancestors :none
    policy.object_src :none
    policy.font_src :self, :data, tiles
    policy.img_src :self, :data, :blob, tiles
    policy.worker_src :self, :blob
    policy.style_src :self, :unsafe_inline
    if Rails.env.development?
      # Vite React refresh injects an inline bootstrap during local development.
      policy.script_src :self, :unsafe_inline, "http://localhost:3038", "http://127.0.0.1:3038"
      policy.connect_src :self, tiles, "ws://localhost:3038", "ws://127.0.0.1:3038", "http://localhost:3038", "http://127.0.0.1:3038"
    else
      policy.script_src :self
      policy.connect_src :self, tiles
    end
  end
end
