class SupportForm
  include ActiveModel::Model
  include ActiveModel::Validations

  EMAIL_REGEX = /.*@.*/
  I_NEED_HELP_WITH_OPTIONS = %w[government_service_team public].freeze
  REQUEST_TYPE_OPTIONS = %w[help_using technical_issue feature_request general_question something_else].freeze

  attr_accessor :i_need_help_with, :request_type, :message, :name, :email_address

  validates :i_need_help_with, presence: true, inclusion: { in: I_NEED_HELP_WITH_OPTIONS }
  validates :request_type, inclusion: { in: REQUEST_TYPE_OPTIONS }, on: %i[request_type submit]
  validates :email_address, presence: true, format: { with: EMAIL_REGEX, message: :invalid_email }, on: :submit
  validates :name, presence: true, on: :submit
  validate :message_present, on: :submit

  def message_label
    I18n.t("helpers.label.support_form.request_details.#{request_type}")
  end

  def submit
    return false if invalid?(:submit)

    tags = {
      "general_question" => %w[govuk_forms_enquiries],
    }.fetch(request_type, %w[govuk_forms_support])
    tags << "govuk_forms_request_type_#{request_type}" if request_type.present?

    ZendeskTicketService.create!(
      comment: { body: zendesk_message },
      requester: { name:, email: email_address },
      tags:,
    )
  end

private

  def message_present
    return if message.present?

    error_message = REQUEST_TYPE_OPTIONS.include?(request_type) ? :"blank_#{request_type}" : :blank
    errors.add(:message, :blank, message: error_message)
  end

  def zendesk_message
    <<~MESSAGE
      Request type: #{request_type_label}

      #{message_label}

      #{message}
    MESSAGE
  end

  def request_type_label
    I18n.t("helpers.label.support_form.request_type_options.#{request_type}")
  end
end
