//
//  LogPDF.swift
//  GustavWeights
//
//  Lays HTML out on pages with the system print renderer.
//

import UIKit

enum LogPDF {
    /// A PDF of `html`, on US Letter where it is the usual paper, on A4 elsewhere.
    @MainActor
    static func data(html: String, locale: Locale = .current) -> Data {
        let size = locale.measurementSystem == .us
            ? CGSize(width: 612, height: 792)
            : CGSize(width: 595, height: 842)
        let renderer = PageRenderer(paper: CGRect(origin: .zero, size: size))
        renderer.addPrintFormatter(UIMarkupTextPrintFormatter(markupText: html), startingAtPageAt: 0)

        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = [kCGPDFContextTitle as String: LogReport.title]
        return UIGraphicsPDFRenderer(bounds: renderer.paperRect, format: format).pdfData { context in
            let pages = renderer.numberOfPages
            renderer.prepare(forDrawingPages: NSRange(location: 0, length: pages))
            for page in 0..<pages {
                context.beginPage()
                renderer.drawPage(at: page, in: context.pdfContextBounds)
            }
        }
    }

    /// The paper is normally set by a printer, here it is fixed.
    private final class PageRenderer: UIPrintPageRenderer {
        private let paper: CGRect

        init(paper: CGRect) {
            self.paper = paper
            super.init()
        }

        override var paperRect: CGRect { paper }
        override var printableRect: CGRect { paper.insetBy(dx: 48, dy: 48) }
    }
}
