require "test_helper"

class ValidationDocumentsControllerTest < ActionDispatch::IntegrationTest
  test "should get index" do
    get validation_documents_index_url
    assert_response :success
  end

  test "should get create" do
    get validation_documents_create_url
    assert_response :success
  end
end
