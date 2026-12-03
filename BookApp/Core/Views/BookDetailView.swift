import Foundation
import SwiftUI

#if os(Windows)
/// Almacén mutable sin `@Observable` para que editar campos en Win32
/// no dispare un `WM_SWIFTUI_REBUILD` en cada tecla ni destruya los controles.
private final class BookDetailDraft {
    var title: String
    var author: String
    var totalPagesText: String
    var coverColor: BookColor
    var isRead: Bool
    var dueDate: Date?

    init(book: Book, dueDate: Date?) {
        self.title = book.title
        self.author = book.author ?? ""
        self.totalPagesText = book.totalPages.map(String.init) ?? ""
        self.coverColor = book.coverColor
        self.isRead = book.isRead
        self.dueDate = dueDate
    }
}
#endif

/// Detalle de un libro. Edita una copia local y guarda los cambios en el ViewModel
/// al pulsar "Guardar" para evitar reconstruir la lista en cada tecla.
/// La fecha la edita la vista del plugin de fechas, que el detalle conoce directamente.
struct BookDetailView: View {
    @Binding var book: Book
    @Binding var dueDate: Date?
#if os(Windows)
    var onDone: (() -> Void)? = nil
    @State private var draft: BookDetailDraft
    @State private var hasDueDate: Bool
    @State private var showTitleError = false

    init(book: Binding<Book>, dueDate: Binding<Date?>, onDone: (() -> Void)? = nil) {
        _book = book
        _dueDate = dueDate
        self.onDone = onDone
        let currentBook = book.wrappedValue
        let currentDueDate = dueDate.wrappedValue
        _draft = State(wrappedValue: BookDetailDraft(book: currentBook, dueDate: currentDueDate))
        _hasDueDate = State(wrappedValue: currentDueDate != nil)
    }
#else
#if canImport(SwiftOpenUI)
    @Environment(\.navigate) private var navigate
#else
    @Environment(\.dismiss) private var dismiss
#endif

    @State private var title: String
    @State private var author: String
    @State private var totalPagesText: String
    @State private var coverColor: BookColor
    @State private var isRead: Bool
    @State private var draftDueDate: Date?

    init(book: Binding<Book>, dueDate: Binding<Date?>) {
        _book = book
        _dueDate = dueDate
        let current = book.wrappedValue
        _title = State(wrappedValue: current.title)
        _author = State(wrappedValue: current.author ?? "")
        _totalPagesText = State(wrappedValue: current.totalPages.map(String.init) ?? "")
        _coverColor = State(wrappedValue: current.coverColor)
        _isRead = State(wrappedValue: current.isRead)
        _draftDueDate = State(wrappedValue: dueDate.wrappedValue)
    }

    private var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }
#endif

    var body: some View {
#if os(Windows)
        VStack(alignment: .leading, spacing: 10) {
            TextField("Título del libro", text: Binding(
                get: { draft.title },
                set: { draft.title = $0 }
            ))
            TextField("Autor (opcional)", text: Binding(
                get: { draft.author },
                set: { draft.author = $0 }
            ))
            TextField("Total de páginas (opcional)", text: Binding(
                get: { draft.totalPagesText },
                set: { draft.totalPagesText = $0 }
            ))
            Picker("Color", selection: Binding(
                get: { draft.coverColor },
                set: { draft.coverColor = $0 }
            )) {
                ForEach(BookColor.allCases) { color in
                    Text(color.rawValue).tag(color)
                }
            }
            Toggle("Leído", isOn: Binding(
                get: { draft.isRead },
                set: { draft.isRead = $0 }
            ))
            Toggle("Fecha de vencimiento", isOn: Binding(
                get: { hasDueDate },
                set: { newValue in
                    hasDueDate = newValue
                    draft.dueDate = newValue ? (draft.dueDate ?? Date()) : nil
                }
            ))
            if hasDueDate {
                DatePicker("Vence", selection: Binding(
                    get: { draft.dueDate ?? Date() },
                    set: { draft.dueDate = $0 }
                ))
            }

            if showTitleError {
                Text("Introduce un título para guardar.")
                    .bookCaption(color: .red)
            }

            Spacer(minLength: 0)

            HStack {
                Spacer()
                Button("Guardar") {
                    let trimmedTitle = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmedTitle.isEmpty else {
                        showTitleError = true
                        return
                    }
                    showTitleError = false
                    let trimmedAuthor = draft.author.trimmingCharacters(in: .whitespacesAndNewlines)
                    let pages = Int(draft.totalPagesText.trimmingCharacters(in: .whitespacesAndNewlines))
                    var updated = book
                    updated.title = trimmedTitle
                    updated.author = trimmedAuthor.isEmpty ? nil : trimmedAuthor
                    updated.totalPages = pages
                    updated.coverColor = draft.coverColor
                    updated.isRead = draft.isRead
                    book = updated
                    dueDate = hasDueDate ? (draft.dueDate ?? Date()) : nil
                    onDone?()
                }
            }
        }
        .padding(16)
#else
        Form {
            TextField("Título del libro", text: $title)
            TextField("Autor (opcional)", text: $author)
            TextField("Total de páginas (opcional)", text: $totalPagesText)
            Picker("Color", selection: $coverColor) {
                ForEach(BookColor.allCases) { color in
                    Text(color.rawValue).tag(color)
                }
            }
            Toggle("Leído", isOn: $isRead)
            DueDateDetailView(dueDate: $draftDueDate)

            Section {
                Button("Guardar") {
                    saveChanges()
                }
                .disabled(trimmedTitle.isEmpty)
            }
        }
        .navigationTitle(trimmedTitle.isEmpty ? book.title : trimmedTitle)
#endif
    }

#if !os(Windows)
    private func saveChanges() {
        var updated = book
        updated.title = trimmedTitle
        let trimmedAuthor = author.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.author = trimmedAuthor.isEmpty ? nil : trimmedAuthor
        let trimmedPages = totalPagesText.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.totalPages = trimmedPages.isEmpty ? nil : Int(trimmedPages)
        updated.coverColor = coverColor
        updated.isRead = isRead

        book = updated
        dueDate = draftDueDate

#if canImport(SwiftOpenUI)
        navigate.pop()
#else
        dismiss()
#endif
    }
#endif
}
