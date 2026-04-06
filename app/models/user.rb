class User < ApplicationRecord
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable,
         :timeoutable

  belongs_to :company

  validates :name, :role, :company, presence: true

  enum :role, { admin: 0, analyst: 1 }, prefix: true
end
