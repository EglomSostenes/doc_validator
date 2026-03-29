module ApplicationHelper
  def status_badge(status)
    render "shared/badge", status: status
  end
end
