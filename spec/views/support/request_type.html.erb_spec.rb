require "rails_helper"

describe "support/request_type.html.erb", type: :view do
  before do
    assign(:support_form, SupportForm.new(i_need_help_with: "government_service_team"))

    render template: "support/request_type"
  end

  it "asks what the user wants to contact us about" do
    expect(rendered).to have_css("h1 legend, legend h1", text: "What do you want to contact us about?")
    expect(rendered).to have_field("support_form[request_type]", type: :radio, visible: :all).exactly(5).times
    expect(rendered).to have_field("Help using GOV.UK Forms", type: :radio, visible: :all)
    expect(rendered).to have_field("A technical problem", type: :radio, visible: :all)
    expect(rendered).to have_field("A suggestion for a new feature or improvement", type: :radio, visible: :all)
    expect(rendered).to have_field("Another question about GOV.UK Forms", type: :radio, visible: :all)
    expect(rendered).to have_field("Something else", type: :radio, visible: :all)
  end

  it "shows hints to help users choose between the options" do
    expect(rendered).to have_css(".govuk-radios__hint", text: "For example, how to set up a question or publish a form")
    expect(rendered).to have_css(".govuk-radios__hint", text: "Something is not working as you expected")
    expect(rendered).to have_css(".govuk-radios__hint", text: "For example, who can use it or how we handle data")
  end

  it "separates 'Something else' from the other options with a divider" do
    expect(rendered).to have_css(".govuk-radios__divider + .govuk-radios__item", text: "Something else")
  end

  it "shows an error summary when a request type has not been selected" do
    support_form = SupportForm.new(i_need_help_with: "government_service_team")
    support_form.invalid?(:request_type)
    assign(:support_form, support_form)

    render template: "support/request_type"

    expect(rendered).to have_css ".govuk-error-summary"
    expect(rendered).to have_link("Select what you want to contact us about", href: "#support-form-request-type-field-error")
  end
end
