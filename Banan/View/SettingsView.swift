import SwiftUI
import SwiftData

private let brandColor = Color(red: 0.31, green: 0.38, blue: 0.62)

// MARK: - صفحة الإعدادات الرئيسية
struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var vm = SettingsViewModel()

    var body: some View {
        @Bindable var vm = vm

        List {
            Section {
                Button {
                    vm.startEditingName()
                } label: {
                    VStack(spacing: 8) {
                        ZStack {
                            Circle().fill(brandColor)
                            if vm.initial.isEmpty {
                                Image(systemName: "person.fill")
                                    .font(.largeTitle)
                                    .foregroundStyle(.white)
                            } else {
                                Text(vm.initial)
                                    .font(.largeTitle.bold())
                                    .foregroundStyle(.white)
                            }
                        }
                        .frame(width: 80, height: 80)

                        HStack(spacing: 6) {
                            Text(vm.displayName)
                                .font(.headline)
                                .foregroundStyle(vm.userName.isEmpty ? .secondary : .primary)
                            Image(systemName: "pencil")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
                .listRowBackground(Color.clear)
            }

            Section("الاختصارات") {
                NavigationLink {
                    ShortcutsPage(vm: vm)
                } label: {
                    Label("اختصاراتي", systemImage: "bolt.fill")
                }
            }

            Section("التفضيلات") {
                NavigationLink {
                    PreferencesPage(vm: vm)
                } label: {
                    Label("تفضيلاتي", systemImage: "slider.horizontal.3")
                }
            }

            Section {
                Button("تسجيل خروج", role: .destructive) {
                    vm.logout()
                }
            }
        }
        .navigationTitle("الإعدادات")
        .navigationBarTitleDisplayMode(.inline)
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

            Button {
                showAdd = true
            } label: {
                Text("إضافة اختصار +")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(brandColor)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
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
            Section("تفضيلات الكيبورد") {
                Toggle("تباين عالي في أزرار الكيبورد", isOn: $vm.highContrastKeyboard)
                Toggle("إظهار الحرف العربي تحت الإشارة", isOn: $vm.showLettersUnderSigns)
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
