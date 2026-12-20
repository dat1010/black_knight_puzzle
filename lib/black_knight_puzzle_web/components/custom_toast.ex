defmodule CustomToast do
  def toast_class_fn(assigns) do
    [
      "notification is-light toast-notification",
      assigns[:kind] == :info && "is-info",
      assigns[:kind] == :error && "is-danger"
    ]
  end
end
