# frozen_string_literal: true

class IndexAuthorizationsOnSubjectAndMembership < ActiveRecord::Migration[8.1]
  # Backs the `Authorized.authorized_for_user` join, which matches on
  # (subject_class, subject_id) and filters on membership_id. Built concurrently
  # so the hot authorization path isn't write-locked while it builds.
  disable_ddl_transaction!

  def change
    add_index :authorizations, %i[subject_class subject_id membership_id],
              name: 'index_authorizations_on_subject_and_membership',
              algorithm: :concurrently,
              if_not_exists: true
  end
end
