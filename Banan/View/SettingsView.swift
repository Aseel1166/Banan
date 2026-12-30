import SwiftUI
import SwiftData

private let brandColor = Color(red: 0.31, green: 0.38, blue: 0.62)

// MARK: - صفحة الإعدادات الرئيسية
struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var vm = SettingsViewModel()
    @AppStorage("isDarkModeEnabled") private var isDarkModeEnabled = false

    var body: some View {
        @Bindable var vm = vm

        List {
            Section {
                VStack(spacing: 16) {
                    AppLogoView()
                        .frame(width: 88, height: 88)
                        .accessibilityLabel("شعار تطبيق بنان")

                    VStack(spacing: 12) {
                        Text("نبذة عن التطبيق")
                            .font(.title3.bold())
                            .multilineTextAlignment(.center)

                        Text("تطبيق يساعد على تسهيل التواصل بين مستخدمي لغة الإشارة والأشخاص من حولهم بطريقة بسيطة وسريعة.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.horizontal, 12)
                    }
                    .frame(maxWidth: .infinity)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
            }

            Section("العام") {
                Toggle(isOn: $isDarkModeEnabled) {
                    Label("الوضع الليلي", systemImage: isDarkModeEnabled ? "moon.fill" : "sun.max.fill")
                }
            }

            Section("التخصيص") {
                NavigationLink {
                    PreferencesPage(vm: vm)
                } label: {
                    Label("تفضيلاتي", systemImage: "slider.horizontal.3")
                }

                NavigationLink {
                    ShortcutsPage(vm: vm)
                } label: {
                    Label("اختصاراتي", systemImage: "bolt.fill")
                }
            }
        }
        .navigationTitle("الإعدادات")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.headline.weight(.semibold))
                        .frame(width: 36, height: 36)
                }
                .accessibilityLabel("إغلاق الإعدادات")
            }
        }
        .alert("اسم المستخدم", isPresented: $vm.showEditName) {
            TextField("اكتبي اسمك", text: $vm.editedName)
            Button("حفظ") { vm.saveName() }
            Button("إلغاء", role: .cancel) { }
        }
        .onAppear {
            vm.configure(context: modelContext)
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

// MARK: - صفحة اختصاراتي
struct ShortcutsPage: View {
    @Bindable var vm: SettingsViewModel
    @State private var showAdd = false

    var body: some View {
        VStack(spacing: 0) {
            Text("لكل اختصار إيموجي. الاختصارات المفعّلة تظهر لك في كيبورد الأصم، وإذا ضغطتها يظهر نصها في المحادثة.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding()

            List {
                ForEach(vm.shortcuts) { shortcut in
                    HStack {
                        Text(shortcut.emoji)
                            .font(.title2)
                        Text(shortcut.text)
                        Spacer()
                        Toggle("", isOn: Binding(
                            get: { shortcut.isEnabled },
                            set: { vm.setEnabled($0, for: shortcut) }
                        ))
                        .labelsHidden()
                    }
                }
                .onDelete(perform: vm.deleteShortcuts)
            }
            .listStyle(.plain)

            // A capsule that is only as wide as its content, like the app's other main buttons.
            // In a right-to-left layout the "+" sits at the start, on the right.
            Button {
                showAdd = true
            } label: {
                Label("إضافة اختصار", systemImage: "plus")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .padding(.vertical, 14)
                    .padding(.horizontal, 28)
                    .background(brandColor, in: Capsule())
            }
            .padding()
        }
        .navigationTitle("اختصاراتي")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showAdd) {
            SettingsAddShortcutView(vm: vm)
        }
    }
}

// MARK: - صفحة تفضيلاتي
struct PreferencesPage: View {
    @Bindable var vm: SettingsViewModel

    var body: some View {
        List {
            Section {
                Toggle("إظهار الحرف العربي تحت الإشارة", isOn: $vm.showLettersUnderSigns)
                Toggle("إظهار النص العربي تحت الكتابة", isOn: $vm.showsDraftCaption)
            } header: {
                Text("تفضيلات الكيبورد")
            } footer: {
                Text("يظهر ما تكتبه بالعربي بخط رمادي صغير تحت الإشارات في خانة الكتابة.")
            }

            Section {
                Toggle("إظهار النص العربي تحت الرسائل", isOn: $vm.showsCaptions)
            } header: {
                Text("عرض الرسائل")
            } footer: {
                Text("يظهر نص كل رسالة بالعربي بخط رمادي تحت رسائل الإشارات، عشان تقرأ الكلام الكامل بسهولة.")
            }

            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text("سرعة الصوت")
                    Slider(value: $vm.speechRate, in: SpeechService.rateRange, step: 0.05) {
                        Text("سرعة الصوت")
                    } minimumValueLabel: {
                        Text("بطيء")
                    } maximumValueLabel: {
                        Text("سريع")
                    }
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                }
            } header: {
                Text("النطق")
            } footer: {
                Text("تُنطق الرسالة بصوت عالٍ عند الضغط على زر السماعة، جنب صندوق الكتابة أو جنب الرسالة.")
            }
        }
        .navigationTitle("تفضيلاتي")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct AppLogoView: View {
    var body: some View {
        Image("BananLogo")
            .resizable()
            .scaledToFit()
            .accessibilityLabel("شعار تطبيق بنان")
    }
}

struct AboutAppPage: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "hands.sparkles.fill")
                .font(.system(size: 72))
                .foregroundStyle(brandColor)
                .accessibilityLabel("شعار تطبيق بنان")

            Text("بنان")
                .font(.title.bold())

            Text("تطبيق يساعد على تسهيل التواصل بين مستخدمي لغة الإشارة والأشخاص من حولهم بطريقة بسيطة وسريعة.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .navigationTitle("نبذة عن التطبيق")
        .navigationBarTitleDisplayMode(.inline)
    }
}
