import Foundation
import SwiftUI

/// Formulario modal para crear un libro nuevo.
struct AddBookView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var title: String = ""
    @State private var author: String = ""
    @State private var totalPagesText: String = ""
    @State private var coverColor: BookColor = .blue

    let onCreate: (Book) -> Void
    var onCancel: () -> Void = {}

    private var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
#if os(Linux)
        // En GTK4 la barra del NavigationStack/.toolbar aparece solo tras la primera
        // reconstrucción de la vista (al hacer clic). Usamos una cabecera propia, estable desde el inicio.
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text("Nuevo libro")
                    .font(.headline)
                Spacer()
                Button("Cancelar") {
                    onCancel()
                    dismiss()
                }
                Button("Guardar") {
                    saveBook()
                }
                .disabled(trimmedTitle.isEmpty)
            }
            .padding(.horizontal, 12)
            .padding(.top, 10)

            formContent
        }
#else
        NavigationStack {
            formContent
            .navigationTitle("Nuevo libro")
            .toolbar {
                Button("Cancelar") {
                    onCancel()
                    dismiss()
                }
                Button("Guardar") {
                    saveBook()
                }
                .disabled(trimmedTitle.isEmpty)
            }
        }
#endif
    }

    private var formContent: some View {
        Form {
            Section(header: Text("Datos del libro")) {
                TextField("Título", text: $title)
                TextField("Autor (opcional)", text: $author)
                TextField("Total de páginas (opcional)", text: $totalPagesText)
            }

            Section(header: Text("Identificación")) {
                Picker("Color", selection: $coverColor) {
                    ForEach(BookColor.allCases) { color in
                        Text(color.rawValue).tag(color)
                    }
                }
            }
        }
    }

    private func saveBook() {
        let trimmedAuthor = author.trimmingCharacters(in: .whitespacesAndNewlines)
        let pages = Int(totalPagesText.trimmingCharacters(in: .whitespacesAndNewlines))
        let book = Book(
            title: trimmedTitle,
            author: trimmedAuthor.isEmpty ? nil : trimmedAuthor,
            totalPages: pages,
            coverColor: coverColor
        )
        onCreate(book)
        dismiss()
    }
}

