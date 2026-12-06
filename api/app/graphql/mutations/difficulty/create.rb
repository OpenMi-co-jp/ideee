module Mutations
  class Difficulty::Create < BaseMutation
    graphql_name 'CreateDifficulty'

    argument :idea_id, Integer, required: true, description: 'アイデアID'
    argument :user_id, Integer, required: false, description: '（無視されます。投票者はログインユーザー）ユーザーID'
    argument :level, String, required: true, description: '難易度レベル'

    field :difficulty, Types::DifficultyType, null: true, description: '難易度'
    field :success, Boolean, null: false, description: '成功フラグ'
    field :errors, [String], null: true, description: 'エラーメッセージのリスト'

    def resolve(**args)
      idea = ::Idea.published.find_by(id: args[:idea_id])
      return { success: false, errors: ['アイデアが見つかりません'] } if idea.nil?

      # enum に無い値を代入すると ArgumentError になり 500 を返してしまうため、先に弾く
      unless ::Difficulty.levels.key?(args[:level])
        return { success: false, errors: ["難易度レベルは #{::Difficulty.levels.keys.join('、')} のいずれかを指定してください"] }
      end

      difficulty = ::Difficulty.new(
        idea_id: idea.id,
        user_id: context[:current_user].id,
        level: args[:level]
      )
      difficulty.save!
      IdeaJob::UpdateDifficultyJob.perform_later(idea.id)
      Notifications::UpdateDifficultyJob.perform_later(context[:current_user], difficulty) unless context[:current_user].id == idea.user_id
      {
        difficulty:,
        success: true
      }
    rescue ActiveRecord::RecordInvalid => e
      {
        success: false,
        errors: e.record.errors.full_messages
      }
    end
  end
end
