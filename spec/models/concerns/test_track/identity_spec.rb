require 'rails_helper'

RSpec.describe TestTrack::Identity do
  subject { Clown.new(id: 1234) }

  describe ".test_track_identifier" do
    context "#test_track_ab" do
      let(:identity_session_locator) { instance_double(TestTrack::IdentitySessionLocator) }
      let(:visitor_dsl) { instance_double(TestTrack::VisitorDsl, ab: false) }

      before do
        allow(TestTrack::IdentitySessionLocator).to receive(:new).and_return(identity_session_locator)
        allow(identity_session_locator).to receive(:with_visitor).and_yield(visitor_dsl)
      end

      it "delegates to the session locator" do
        expect(subject.test_track_ab(:blue_button, context: :spec)).to be false

        expect(TestTrack::IdentitySessionLocator).to have_received(:new).with(subject)
        expect(identity_session_locator).to have_received(:with_visitor)
        expect(visitor_dsl).to have_received(:ab).with(:blue_button, context: :spec)
      end
    end

    context "#test_track_vary" do
      def vary_side_dish
        subject.test_track_vary(:side_dish, context: :spec) do |v|
          v.when(:soup) { "soups on" }
          v.default(:salad) { "salad please" }
        end
      end

      let(:identity_session_locator) { instance_double(TestTrack::IdentitySessionLocator) }
      let(:visitor_dsl) { instance_double(TestTrack::VisitorDsl, vary: "salad please") }

      before do
        allow(TestTrack::IdentitySessionLocator).to receive(:new).and_return(identity_session_locator)
        allow(identity_session_locator).to receive(:with_visitor).and_yield(visitor_dsl)
      end

      it "delegates to the session locator" do
        expect(vary_side_dish).to eq "salad please"

        expect(TestTrack::IdentitySessionLocator).to have_received(:new).with(subject)
        expect(identity_session_locator).to have_received(:with_visitor)
        expect(visitor_dsl).to have_received(:vary).with(:side_dish, context: :spec)
      end
    end

    context "#test_track_visitor_id" do
      let(:identity_session_locator) { instance_double(TestTrack::IdentitySessionLocator) }
      let(:visitor_dsl) { instance_double(TestTrack::VisitorDsl, id: "a_fake_id") }

      before do
        allow(TestTrack::IdentitySessionLocator).to receive(:new).and_return(identity_session_locator)
        allow(identity_session_locator).to receive(:with_visitor).and_yield(visitor_dsl)
      end

      it "returns the correct value from the session locator" do
        expect(subject.test_track_visitor_id).to eq 'a_fake_id'
      end
    end

    context "#test_track_sign_up!" do
      let(:identity_session_locator) { instance_double(TestTrack::IdentitySessionLocator) }
      let(:session) { instance_double(TestTrack::WebSession) }

      before do
        allow(TestTrack::IdentitySessionLocator).to receive(:new).and_return(identity_session_locator)
        allow(identity_session_locator).to receive(:with_session).and_yield(session)
        allow(session).to receive(:sign_up!)
      end

      it "delegates to the session locator" do
        subject.test_track_sign_up!

        expect(TestTrack::IdentitySessionLocator).to have_received(:new).with(subject)
        expect(identity_session_locator).to have_received(:with_session)
        expect(session).to have_received(:sign_up!).with(subject)
      end
    end

    context "#test_track_log_in!" do
      let(:identity_session_locator) { instance_double(TestTrack::IdentitySessionLocator) }
      let(:session) { instance_double(TestTrack::WebSession) }

      before do
        allow(TestTrack::IdentitySessionLocator).to receive(:new).and_return(identity_session_locator)
        allow(identity_session_locator).to receive(:with_session).and_yield(session)
        allow(session).to receive(:log_in!)
      end

      it "delegates to the session locator" do
        subject.test_track_log_in! forget_current_visitor: true

        expect(TestTrack::IdentitySessionLocator).to have_received(:new).with(subject)
        expect(identity_session_locator).to have_received(:with_session)
        expect(session).to have_received(:log_in!).with(subject, forget_current_visitor: true)
      end
    end

    context "#test_track_identifier_type" do
      it "returns the configured identifier type" do
        expect(subject.test_track_identifier_type).to eq "clown_id"
      end
    end

    context "#test_track_identifier_value" do
      it "returns the model's identifier" do
        expect(subject.test_track_identifier_value).to eq 1234
      end
    end

    context "with a subclass" do
      subject { Class.new(Clown).new(id: 5678) }

      it "inherits the configured identifier" do
        expect(subject.test_track_identifier_type).to eq "clown_id"
        expect(subject.test_track_identifier_value).to eq 5678
      end
    end

    context "with an overriding method" do
      subject { overriding_clown.new(id: 1234) }

      let(:overriding_clown) do
        Class.new(Clown) do
          def test_track_identifier_value
            "#{super}-override"
          end
        end
      end

      it "can call super" do
        expect(subject.test_track_identifier_value).to eq "1234-override"
      end
    end

    context "with a plain module that wraps the identity" do
      subject { wrapped_class.new(5678) }

      let(:wrapper) do
        Module.new do
          include TestTrack::Identity
          test_track_identifier "user_id", :test_track_user_id
        end
      end

      let(:wrapped_class) do
        shared_identity = wrapper
        Struct.new(:test_track_user_id) { include shared_identity }
      end

      it "uses the wrapper's identifier" do
        expect(subject.test_track_identifier_type).to eq "user_id"
        expect(subject.test_track_identifier_value).to eq 5678
      end
    end

    context "without calling the macro" do
      subject { unconfigured_class.new }

      let(:unconfigured_class) do
        stub_const("UnconfiguredIdentity", Class.new { include TestTrack::Identity })
      end

      it "raises an error naming the missing macro" do
        expect { subject.test_track_identifier_type }
          .to raise_error("UnconfiguredIdentity includes TestTrack::Identity but did not call test_track_identifier")
      end
    end
  end
end
