import SwiftUI

/// Builds a profile's file name from a date and a title, with an example
/// of the result; the raw template stays available under Template.
struct FilenameBuilderSection: View {
    @Binding var export: ExportSettings

    private var recipe: FilenameRecipe? { FilenameRecipe(template: export.filenameTemplate) }

    var body: some View {
        Section("File name") {
            Picker("Date", selection: datePart) {
                Text("Date of the document").tag(Optional(FilenameRecipe.DatePart.documentDate))
                Text("Date of the scan").tag(Optional(FilenameRecipe.DatePart.scanDate))
                Text("No date").tag(Optional(FilenameRecipe.DatePart.noDate))
                if recipe == nil { Text("Custom").tag(nil as FilenameRecipe.DatePart?) }
            }
            if recipe?.date != .noDate {
                Picker("Date format", selection: dateFormat) {
                    ForEach(FilenameRecipe.dateFormats, id: \.self) { Text(verbatim: example(of: $0)).tag($0) }
                    if !FilenameRecipe.dateFormats.contains(dateFormat.wrappedValue) { Text("Custom").tag(dateFormat.wrappedValue) }
                }
            }
            Picker("Title", selection: titlePart) {
                Text("Summary").tag(Optional(FilenameRecipe.TitlePart.summary))
                Text("Type, sender, subject").tag(Optional(FilenameRecipe.TitlePart.typeSenderSubject))
                Text("Sender, type, subject").tag(Optional(FilenameRecipe.TitlePart.senderTypeSubject))
                Text("No title").tag(Optional(FilenameRecipe.TitlePart.noTitle))
                if recipe == nil { Text("Custom").tag(nil as FilenameRecipe.TitlePart?) }
            }
            Picker("Name style", selection: $export.filenameStyle) {
                Text("As written").tag(FilenameStyle.asWritten)
                Text(verbatim: "lowercase-with-hyphens").tag(FilenameStyle.lowercaseHyphens)
            }
            LabeledContent("Example") {
                Text(verbatim: FilenameRecipe.example(for: export) + ".pdf").textSelection(.enabled)
            }
            if let reason = FoundationModelNameSuggester.unavailableReason, recipe?.title != .noTitle {
                Text("\(reason) The title stays empty or becomes \"\(DocumentName.fallback)\"; the date of the document still works.").font(.caption).foregroundStyle(.orange)
            } else {
                Text("The title is written on this Mac by Apple Intelligence from the document's text. The date of the document is the date it was written, or the scan date when none is found.").font(.caption).foregroundStyle(.secondary)
            }
            DisclosureGroup("Template") {
                TextField("Filename template", text: $export.filenameTemplate)
                Text("Tokens: {date}, {time}, {year}, {name}, {docdate}, {sender}, {type}, {subject}, {person}, {page}, {side}").font(.caption).foregroundStyle(.secondary)
                TextField("Date format", text: $export.dateFormat, prompt: Text(verbatim: ExportSettings.defaultDateFormat))
                TextField("Time format", text: $export.timeFormat, prompt: Text(verbatim: ExportSettings.defaultTimeFormat))
                Text("For {date}, {docdate} and {time}: yyyy = year, MM = month, dd = day, HH = hour, mm = minute, ss = second; for example dd.MM.yyyy. Empty uses the default.").font(.caption).foregroundStyle(.secondary)
            }
        }
        Section("Filing") {
            TextField("Subfolder", text: $export.subfolderTemplate, prompt: Text(verbatim: "{sender}/{year}"))
            TextField("Finder tags", text: $export.finderTagsTemplate, prompt: Text(verbatim: "{type}, {person}"))
            LabeledContent("Example") { Text(verbatim: filingExample).textSelection(.enabled) }
            Text("Uses the same tokens as the file name. / separates folder levels inside the saving location, commas separate tags. A level whose tokens are all empty goes to \"\(ScanOutputWriter.unsortedFolderName)\"; an empty tag is left out.").font(.caption).foregroundStyle(.secondary)
        }
    }

    private var filingExample: String {
        let levels = ScanOutputWriter.renderSubfolder(export, date: FilenameRecipe.exampleDate, naming: FilenameRecipe.exampleNaming)
        let tags = ScanOutputWriter.renderTags(export, date: FilenameRecipe.exampleDate, naming: FilenameRecipe.exampleNaming)
        var parts: [String] = []
        if !levels.isEmpty { parts.append(levels.joined(separator: "/") + "/") }
        if !tags.isEmpty { parts.append("Tags: " + tags.joined(separator: ", ")) }
        return parts.isEmpty ? "Saved directly in the saving location, no tags" : parts.joined(separator: "  ")
    }

    private var datePart: Binding<FilenameRecipe.DatePart?> {
        Binding(get: { recipe?.date }, set: { part in
            guard let part else { return }
            var updated = recipe ?? .standard; updated.date = part; export.filenameTemplate = updated.template
        })
    }

    private var titlePart: Binding<FilenameRecipe.TitlePart?> {
        Binding(get: { recipe?.title }, set: { part in
            guard let part else { return }
            var updated = recipe ?? .standard; updated.title = part; export.filenameTemplate = updated.template
        })
    }

    /// An empty format means the default one.
    private var dateFormat: Binding<String> {
        Binding(get: { export.dateFormat.trimmingCharacters(in: .whitespaces).isEmpty ? ExportSettings.defaultDateFormat : export.dateFormat }, set: { export.dateFormat = $0 })
    }

    private func example(of format: String) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = format
        return formatter.string(from: FilenameRecipe.exampleDate)
    }
}
