require 'rails_helper'

RSpec.describe Mutations::Difficulty::Create do
  subject(:graphql_post) { post graphql_path, params: { query:, variables: variables.to_json }, headers: tokens, as: :json }

  let(:user)   { create(:user) }
  let(:tokens) { sign_in(user) }

  let(:query) do
    <<-GQL
      mutation CreateDifficulty($input: CreateDifficultyInput!) {
        createDifficulty(input: $input) {
          difficulty {
            id
            userId
            ideaId
            level
            createdAt
          }
          success
          errors
        }
      }
    GQL
  end

  let(:variables) do
    {
      input: {
        userId: user.id,
        ideaId: idea_id,
        level:
      }
    }
  end

  describe '難易度の作成' do
    context '正しいideaIdを指定している時' do
      let(:idea_id) { create(:idea).id }
      let(:level) { 'easy' }

      it '作成に成功する' do
        graphql_post
        res = response.parsed_body

        expect(res['data']['createDifficulty']['success']).to be_truthy
        expect(res['data']['createDifficulty']['difficulty']['level']).to eq(level)
      end

      # TODO: sidekiqのテスト追加
    end

    context '正しいideaIdを指定していない時' do
      let(:idea_id) { nil }
      let(:level) { 'easy' }

      it '作成に失敗する' do
        graphql_post
        res = response.parsed_body

        expect(res['errors'][0]['message']).to include('Variable $input of type CreateDifficultyInput!')
      end
    end

    context '正しいlevelを指定していない時' do
      let(:idea_id) { create(:idea).id }
      let(:level) { 0 }

      it '作成に失敗する' do
        graphql_post
        res = response.parsed_body

        expect(res['errors'][0]['message']).to include('Variable $input of type CreateDifficultyInput!')
      end
    end

    context 'levelがenumに無い文字列の時' do
      let(:idea_id) { create(:idea).id }
      let(:level) { 'とてもむずかしい' }

      it '500にならず、失敗として返る' do
        expect { graphql_post }.not_to change(::Difficulty, :count)

        expect(response).to have_http_status(:ok)
        payload = response.parsed_body['data']['createDifficulty']
        expect(payload['success']).to be false
        expect(payload['difficulty']).to be_nil
        expect(payload['errors']).to include(a_string_including('難易度レベルは'))
      end
    end
  end
end
