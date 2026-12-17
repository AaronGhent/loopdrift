#include "flutter_window.h"

#include <flutter/method_result.h>
#include <flutter/standard_method_codec.h>
#include <wincred.h>

#include <optional>
#include <string>
#include <vector>

#include "flutter/generated_plugin_registrant.h"

namespace {

std::wstring Utf8ToWide(const std::string& value) {
  if (value.empty()) return std::wstring();
  const int size = ::MultiByteToWideChar(
      CP_UTF8, 0, value.data(), static_cast<int>(value.size()), nullptr, 0);
  std::wstring result(size, L'\0');
  ::MultiByteToWideChar(CP_UTF8, 0, value.data(),
                        static_cast<int>(value.size()), result.data(), size);
  return result;
}

std::string GetStringArg(const flutter::EncodableMap& args,
                         const char* name) {
  const auto found = args.find(flutter::EncodableValue(std::string(name)));
  if (found == args.end()) return std::string();
  const auto* value = std::get_if<std::string>(&found->second);
  return value == nullptr ? std::string() : *value;
}

std::wstring TargetName(const std::string& key) {
  return L"nz.aghent.loopdrift.secret_store:" + Utf8ToWide(key);
}

void HandleSecretCall(
    const flutter::MethodCall<flutter::EncodableValue>& call,
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  const auto* args = std::get_if<flutter::EncodableMap>(call.arguments());
  if (args == nullptr) {
    result->Error("secret_store_failed", "Missing arguments");
    return;
  }
  const std::string key = GetStringArg(*args, "key");
  if (key.empty()) {
    result->Error("secret_store_failed", "Secret key is empty");
    return;
  }
  const std::wstring target = TargetName(key);
  if (call.method_name() == "write") {
    const std::string value = GetStringArg(*args, "value");
    std::vector<BYTE> blob(value.begin(), value.end());
    CREDENTIALW credential = {};
    credential.Type = CRED_TYPE_GENERIC;
    credential.TargetName = const_cast<LPWSTR>(target.c_str());
    credential.CredentialBlobSize = static_cast<DWORD>(blob.size());
    credential.CredentialBlob = blob.empty() ? nullptr : blob.data();
    credential.Persist = CRED_PERSIST_LOCAL_MACHINE;
    credential.UserName = const_cast<LPWSTR>(L"loopdrift");
    if (!::CredWriteW(&credential, 0)) {
      result->Error("secret_store_failed",
                    "Credential Manager write failed: " +
                        std::to_string(::GetLastError()));
      return;
    }
    result->Success();
    return;
  }
  if (call.method_name() == "read") {
    PCREDENTIALW credential = nullptr;
    if (!::CredReadW(target.c_str(), CRED_TYPE_GENERIC, 0, &credential)) {
      const DWORD error = ::GetLastError();
      if (error == ERROR_NOT_FOUND) {
        result->Success();
      } else {
        result->Error("secret_store_failed",
                      "Credential Manager read failed: " +
                          std::to_string(error));
      }
      return;
    }
    std::string value;
    if (credential->CredentialBlob != nullptr &&
        credential->CredentialBlobSize > 0) {
      value.assign(
          reinterpret_cast<const char*>(credential->CredentialBlob),
          credential->CredentialBlobSize);
    }
    ::CredFree(credential);
    result->Success(flutter::EncodableValue(value));
    return;
  }
  if (call.method_name() == "delete") {
    if (!::CredDeleteW(target.c_str(), CRED_TYPE_GENERIC, 0)) {
      const DWORD error = ::GetLastError();
      if (error != ERROR_NOT_FOUND) {
        result->Error("secret_store_failed",
                      "Credential Manager delete failed: " +
                          std::to_string(error));
        return;
      }
    }
    result->Success();
    return;
  }
  result->NotImplemented();
}

}  // namespace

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
  auto secret_channel =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(),
          "nz.aghent.loopdrift/secret_store",
          &flutter::StandardMethodCodec::GetInstance());
  secret_channel->SetMethodCallHandler(
      [](const auto& call, auto result) {
        HandleSecretCall(call, std::move(result));
      });
  secret_channel_ = std::move(secret_channel);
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
