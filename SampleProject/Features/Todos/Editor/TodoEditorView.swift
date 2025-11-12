import SwiftUI

struct TodoEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel: TodoEditorViewModel
    var onSave: (() -> Void)?

    init(mode: TodoEditorViewModel.Mode,
         environment: AppEnvironment,
         onSave: (() -> Void)? = nil) {
        _viewModel = StateObject(wrappedValue: TodoEditorViewModel(mode: mode, environment: environment))
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Details") {
                    TextField("Title", text: $viewModel.titleText)
                    Toggle("Completed", isOn: $viewModel.isCompleted)
                }
            }
            .navigationTitle(viewModel.mode.title)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        Task { await save() }
                    }
                    .disabled(viewModel.titleText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || viewModel.isSaving)
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", role: .cancel) { dismiss() }
                }
            }
            .overlay(alignment: .center) {
                if viewModel.isSaving {
                    ProgressView()
                }
            }
        }
    }

    private func save() async {
        let result = await viewModel.save()
        if result != nil {
            onSave?()
            dismiss()
        }
    }
}

#Preview {
    TodoEditorView(mode: .create, environment: .preview)
}
