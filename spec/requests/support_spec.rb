require "rails_helper"

RSpec.describe "Support", type: :request do
  describe "GET /support/form" do
    [nil, "not_a_request_type"].each do |request_type|
      it "redirects to the request type page when request_type is #{request_type.inspect}" do
        get support_form_path(request_type:)

        expect(response).to redirect_to(support_request_type_path)
      end
    end
  end

  describe "POST /support/form" do
    it "redirects to the request type page without creating a ticket when request_type is invalid" do
      allow(ZendeskTicketService).to receive(:create!)

      post support_form_path, params: {
        support_form: {
          request_type: "not_a_request_type",
          message: "Help",
          name: "A. User",
          email_address: "test@example.com",
        },
      }

      expect(response).to redirect_to(support_request_type_path)
      expect(ZendeskTicketService).not_to have_received(:create!)
    end
  end

  describe "GET /support/request-type" do
    it "preselects the request type passed in the query string" do
      get support_request_type_path(request_type: "feature_request")

      expect(Capybara.string(response.body))
        .to have_checked_field("support_form[request_type]", with: "feature_request", visible: :all)
    end
  end

  describe "legacy support URLs" do
    {
      "/support/help-using-forms" => "help_using",
      "/support/question-about-forms" => "general_question",
    }.each do |path, request_type|
      it "temporarily redirects #{path} to the #{request_type} form" do
        get path

        expect(response).to have_http_status(:found)
        expect(response).to redirect_to(support_form_path(request_type:))
      end
    end
  end
end
