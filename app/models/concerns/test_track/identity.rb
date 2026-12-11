module TestTrack::Identity
  extend ActiveSupport::Concern

  module ClassMethods
    def test_track_identifier(identifier_type, identifier_value_method)
      config = [identifier_type, identifier_value_method].freeze
      config_module = Module.new do
        define_method(:test_track_identifier_config) { config }
        private :test_track_identifier_config
      end
      include config_module
    end
  end

  def test_track_identifier_type
    test_track_identifier_config.first
  end

  def test_track_identifier_value
    send(test_track_identifier_config.last)
  end

  def test_track_ab(*args)
    locator = TestTrack::IdentitySessionLocator.new(self)
    locator.with_visitor do |v|
      v.ab(*args)
    end
  end

  def test_track_vary(*args, &block)
    locator = TestTrack::IdentitySessionLocator.new(self)
    locator.with_visitor do |v|
      v.vary(*args, &block)
    end
  end

  def test_track_visitor_id
    locator = TestTrack::IdentitySessionLocator.new(self)
    locator.with_visitor(&:id)
  end

  def test_track_sign_up!
    locator = TestTrack::IdentitySessionLocator.new(self)
    locator.with_session do |session|
      session.sign_up! self
    end
  end

  def test_track_log_in!(opts = {})
    locator = TestTrack::IdentitySessionLocator.new(self)
    locator.with_session do |session|
      session.log_in! self, opts
    end
  end

  private

  def test_track_identifier_config
    raise "#{self.class} includes TestTrack::Identity but did not call test_track_identifier"
  end
end
