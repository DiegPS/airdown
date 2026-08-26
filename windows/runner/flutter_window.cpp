#include "flutter_window.h"

#include <optional>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>

#include "flutter/generated_plugin_registrant.h"

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  auto activity_channel =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(),
          "airdown/windows_activity",
          &flutter::StandardMethodCodec::GetInstance());
  activity_channel->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
        if (call.method_name() != "setActivity") {
          result->NotImplemented();
          return;
        }
        const auto* arguments =
            std::get_if<flutter::EncodableMap>(call.arguments());
        if (arguments == nullptr) {
          result->Error("invalid_arguments", "Expected an argument map.");
          return;
        }
        const auto active_it = arguments->find(flutter::EncodableValue("active"));
        const bool active = active_it != arguments->end() &&
                            std::get_if<bool>(&active_it->second) != nullptr &&
                            std::get<bool>(active_it->second);
        ::SetThreadExecutionState(active
            ? ES_CONTINUOUS | ES_SYSTEM_REQUIRED
            : ES_CONTINUOUS);

        if (!taskbar_list_) {
          ::CoCreateInstance(CLSID_TaskbarList, nullptr, CLSCTX_INPROC_SERVER,
                             IID_PPV_ARGS(&taskbar_list_));
          if (taskbar_list_) taskbar_list_->HrInit();
        }
        if (taskbar_list_) {
          if (!active) {
            taskbar_list_->SetProgressState(GetHandle(), TBPF_NOPROGRESS);
          } else {
            const auto progress_it =
                arguments->find(flutter::EncodableValue("progress"));
            const auto* progress = progress_it == arguments->end()
                ? nullptr
                : std::get_if<double>(&progress_it->second);
            if (progress == nullptr || *progress <= 0.0) {
              taskbar_list_->SetProgressState(GetHandle(), TBPF_INDETERMINATE);
            } else {
              taskbar_list_->SetProgressState(GetHandle(), TBPF_NORMAL);
              const auto value = static_cast<ULONGLONG>(*progress * 1000.0);
              taskbar_list_->SetProgressValue(GetHandle(), value, 1000);
            }
          }
        }
        result->Success();
      });
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  ::SetThreadExecutionState(ES_CONTINUOUS);
  if (taskbar_list_) {
    taskbar_list_->SetProgressState(GetHandle(), TBPF_NOPROGRESS);
    taskbar_list_.Reset();
  }
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
