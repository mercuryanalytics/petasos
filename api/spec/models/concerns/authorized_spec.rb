# frozen_string_literal: true

require 'rails_helper'

# The Authorized concern is mixed into Client, Project, and Report. We exercise
# it through Client because Client's :name validation makes building fixtures
# straightforward.
RSpec.describe Authorized, type: :model do
  let(:user) { create(:user) }
  let(:other_user) { create(:user) }
  let(:client) { create(:client) }
  let(:other_client) { create(:client) }
  let(:membership) { create(:membership, user_id: user.id, client_id: client.id) }
  let(:other_membership) { create(:membership, user_id: other_user.id, client_id: other_client.id) }

  describe '.authorized_for_user' do
    it 'returns only records that have a matching authorization for the given memberships' do
      create(:client_auth, membership_id: membership.id, subject_id: client.id)
      create(:client_auth, membership_id: other_membership.id, subject_id: other_client.id)

      expect(Client.authorized_for_user([membership.id])).to contain_exactly(client)
    end

    it 'returns records authorized for any of the given memberships' do
      create(:client_auth, membership_id: membership.id, subject_id: client.id)
      create(:client_auth, membership_id: other_membership.id, subject_id: other_client.id)

      result = Client.authorized_for_user([membership.id, other_membership.id])
      expect(result).to contain_exactly(client, other_client)
    end

    it 'excludes records whose authorizations are for a different subject_class' do
      project = create(:project, client: client)
      create(:project_auth, membership_id: membership.id, subject_id: project.id)

      expect(Client.authorized_for_user([membership.id])).to be_empty
    end

    it 'returns an empty relation when the membership ids list is empty' do
      create(:client_auth, membership_id: membership.id, subject_id: client.id)

      expect(Client.authorized_for_user([])).to be_empty
    end

    it 'returns an empty relation when no authorizations match the memberships' do
      create(:client_auth, membership_id: other_membership.id, subject_id: other_client.id)

      expect(Client.authorized_for_user([membership.id])).to be_empty
    end

    it 'filters on the subject join when composed with Client#template_authorizations in either order' do
      create(:client_auth, membership_id: other_membership.id, subject_id: client.id)
      project = create(:project, client: client)
      create(:project_auth, membership_id: membership.id, subject_id: project.id, client_id: client.id)

      expect(Client.joins(:template_authorizations).authorized_for_user([membership.id])).to be_empty
      expect(Client.authorized_for_user([membership.id]).joins(:template_authorizations)).to be_empty
    end

    it 'scopes by the host model when included in Project' do
      project = create(:project, client: client)
      other_project = create(:project, client: other_client)
      create(:project_auth, membership_id: membership.id, subject_id: project.id)
      create(:project_auth, membership_id: other_membership.id, subject_id: other_project.id)

      expect(Project.authorized_for_user([membership.id])).to contain_exactly(project)
    end
  end

  describe 'destroying the subject' do
    it 'removes the subject authorizations of the client and of the projects and reports it cascades to' do
      project = create(:project, client: client)
      report = create(:report, project: project)
      kept = create(:client_auth, membership_id: other_membership.id, subject_id: other_client.id)
      # Granted through another client's membership, so destroying the client
      # doesn't reach these via its own memberships.
      [[:client_auth, client], [:project_auth, project], [:report_auth, report]].each do |factory, subject|
        create(factory, membership_id: other_membership.id, subject_id: subject.id)
      end

      expect { client.destroy! }.to change(Authorization, :count).from(4).to(1)
      expect(Authorization.all).to contain_exactly(kept)
    end

    it 'removes the authorization\'s scope links along with it' do
      authorization = create(:client_auth, membership_id: other_membership.id, subject_id: client.id)
      authorization.scopes << create(:scope)

      expect { client.destroy! }.to change { authorization.scopes.reload.count }.from(1).to(0)
    end
  end
end
