# typed: strict
# frozen_string_literal: true

module Noticeable
  extend T::Sig
  extend T::Helpers
  extend ActiveSupport::Concern

  abstract!
  requires_ancestor { ActiveRecord::Base }

  included do
    T.bind(self, T.class_of(ActiveRecord::Base))

    # == Associations ==

    has_many :notifications, as: :noticeable, dependent: (name == "Post" ? nil : :destroy)
  end

  sig { void }
  def revoke_notifications!
    Notification.revoke_all!(Notification.where(noticeable: self))
  end

  sig { params(recipient: User).void }
  def revoke_notification_for!(recipient)
    Notification.revoke_all!(Notification.where(noticeable: self, recipient:))
  end

  # == Interface ==

  sig { abstract.params(recipient: User).returns(T.nilable(Notification::Message)) }
  def notification_message(recipient:); end
end
