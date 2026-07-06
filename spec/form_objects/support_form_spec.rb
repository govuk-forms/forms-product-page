require "rails_helper"

describe SupportForm, type: :model do
  describe "validations" do
    SupportForm::I_NEED_HELP_WITH_OPTIONS.each do |option|
      it "is valid if i_need_help_with is set to #{option}" do
        expect(described_class.new(i_need_help_with: option)).to be_valid
      end
    end

    it "is valid to submit if all attributes are present" do
      support_form = described_class.new(
        i_need_help_with: "government_service_team",
        request_type: "feature_request",
        message: "Add an autosave feature",
        name: "A. User",
        email_address: "test@example.com",
      )

      expect(support_form).to be_valid(:submit)
    end

    %i[i_need_help_with message name email_address].each do |attr|
      it "is not valid to submit if #{attr} is not present" do
        attrs = {
          i_need_help_with: "government_service_team",
          request_type: "feature_request",
          message: "Add an autosave feature",
          name: "A. User",
          email_address: "test@example.com",
        }
        attrs.delete(attr)

        support_form = described_class.new(**attrs)

        expect(support_form).not_to be_valid(:submit)
        expect(support_form.errors).to be_added(attr, :blank)
      end
    end

    {
      "feature_request" => "Enter what you would like to change or improve",
      "general_question" => "Enter your question",
      "help_using" => "Enter what you need help with",
      "something_else" => "Enter what you would like to tell us",
      "technical_issue" => "Enter details of the problem",
    }.each do |request_type, error_message|
      it "uses an error message specific to #{request_type} when message is blank" do
        support_form = described_class.new(
          i_need_help_with: "government_service_team",
          request_type:,
          message: "",
          name: "A. User",
          email_address: "test@example.com",
        )

        expect(support_form).not_to be_valid(:submit)
        expect(support_form.errors).to be_added(:message, :blank)
        expect(support_form.errors.messages_for(:message)).to eq [error_message]
      end
    end

    it "uses the generic error message when message is blank and request type is invalid" do
      support_form = described_class.new(
        i_need_help_with: "government_service_team",
        request_type: "not_a_request_type",
        message: "",
      )

      expect(support_form).not_to be_valid(:submit)
      expect(support_form.errors.messages_for(:message)).to eq ["Enter details of your request"]
    end

    it "is valid to continue from the request type step when a request type is selected" do
      expect(described_class.new(
               i_need_help_with: "government_service_team",
               request_type: "feature_request",
             )).to be_valid(:request_type)
    end

    it "is not valid to continue from the request type step without a request type" do
      support_form = described_class.new(i_need_help_with: "government_service_team")

      expect(support_form).not_to be_valid(:request_type)
      expect(support_form.errors).to be_added(:request_type, :inclusion, value: nil)
    end

    it "is not valid to continue from the request type step with an unknown request type" do
      support_form = described_class.new(i_need_help_with: "government_service_team", request_type: "not_a_request_type")

      expect(support_form).not_to be_valid(:request_type)
      expect(support_form.errors).to be_added(:request_type, :inclusion, value: "not_a_request_type")
    end

    it "is not valid to submit without a request type" do
      support_form = described_class.new(
        i_need_help_with: "government_service_team",
        message: "Add an autosave feature",
        name: "A. User",
        email_address: "test@example.com",
      )

      expect(support_form).not_to be_valid(:submit)
      expect(support_form.errors.messages_for(:request_type)).to eq ["Select what you want to contact us about"]
    end

    it "is not valid to submit if email_address is not an email address" do
      support_form = described_class.new(
        i_need_help_with: "government_service_team",
        request_type: "feature_request",
        message: "Add an autosave feature",
        name: "A. User",
        email_address: "not_an_email_address",
      )

      expect(support_form).not_to be_valid(:submit)
      expect(support_form.errors.where(:email_address, message: :invalid_email)).to be_truthy
    end
  end

  describe "#submit" do
    before do
      allow(ZendeskTicketService).to receive(:create!).and_return(true)
    end

    it "submits the user's message as a Zendesk ticket" do
      support_form = described_class.new(
        i_need_help_with: "government_service_team",
        request_type: "feature_request",
        message: "Add an autosave feature",
        name: "A. User",
        email_address: "test@example.com",
      )

      expect(support_form.submit).to be_truthy
      expect(ZendeskTicketService).to have_received(:create!).with(
        hash_including(
          comment: {
            body: <<~MESSAGE,
              Request type: A suggestion for a new feature or improvement

              What would you like to change or improve?

              Add an autosave feature
            MESSAGE
          },
          requester: { name: "A. User", email: "test@example.com" },
        ),
      )
    end

    it "tags general questions as enquiries" do
      described_class.new(
        i_need_help_with: "government_service_team",
        request_type: "general_question",
        message: "How does GOV.UK Forms work?",
        name: "A. User",
        email_address: "test@example.com",
      ).submit

      expect(ZendeskTicketService).to have_received(:create!).with(
        hash_including(
          tags: %w[govuk_forms_enquiries govuk_forms_request_type_general_question],
        ),
      )
    end

    it "tags support requests with the support tag" do
      described_class.new(
        i_need_help_with: "government_service_team",
        request_type: "technical_issue",
        message: "My form is not loading",
        name: "A. User",
        email_address: "test@example.com",
      ).submit

      expect(ZendeskTicketService).to have_received(:create!).with(
        hash_including(
          tags: %w[govuk_forms_support govuk_forms_request_type_technical_issue],
        ),
      )
    end
  end
end
