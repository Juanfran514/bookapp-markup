import Foundation
import SwiftUI

/// Detalle de un libro. Edita una copia local en `@State` y guarda los cambios
/// en el ViewModel al pulsar "Guardar" para evitar reconstruir la lista en cada tecla.
/// La fecha la edita la vista del plugin de fechas, que el detalle conoce directamente.
struct BookDetailView: View {
    @Binding var book: Book
    @Binding var dueDate: Date?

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

    var body: some View {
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
    }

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
}
