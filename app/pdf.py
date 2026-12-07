# Arma el PDF de un listado o reporte. Solo da formato: las filas ya vienen calculadas por la base.
import io
from datetime import datetime

from reportlab.lib import colors
from reportlab.lib.pagesizes import A4, landscape
from reportlab.lib.styles import ParagraphStyle
from reportlab.lib.units import cm
from reportlab.platypus import Paragraph, SimpleDocTemplate, Spacer, Table, TableStyle

VERDE = colors.HexColor("#1d6b4f")
CLARO = colors.HexColor("#eef5f1")
GRIS = colors.HexColor("#5b6670")

titulo_estilo = ParagraphStyle("titulo", fontName="Helvetica-Bold", fontSize=16, leading=20, textColor=VERDE, spaceAfter=4)
dato_estilo = ParagraphStyle("dato", fontName="Helvetica", fontSize=9, textColor=GRIS, leading=12)
celda_estilo = ParagraphStyle("celda", fontName="Helvetica", fontSize=8, leading=10)
cabecera_estilo = ParagraphStyle("cabecera", parent=celda_estilo, fontName="Helvetica-Bold", textColor=colors.white)


def texto(valor, estilo):
    limpio = str(valor).replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
    return Paragraph(limpio, estilo)


def anchos(encabezados, filas, ancho_total):
    """Reparte el ancho de la pagina segun lo largo del texto de cada columna."""
    largos = []
    for i, e in enumerate(encabezados):
        textos = [len(str(f[i])) for f in filas[:200]] + [len(e)]
        largos.append(min(max(textos), 40) + 4)
    total = sum(largos)
    return [ancho_total * l / total for l in largos]


def pie(lienzo, doc):
    lienzo.saveState()
    lienzo.setFont("Helvetica", 8)
    lienzo.setFillColor(GRIS)
    lienzo.drawString(doc.leftMargin, 1 * cm, "RutasVenezuela - Sistemas de Bases de Datos I - UCAB")
    lienzo.drawRightString(doc.pagesize[0] - doc.rightMargin, 1 * cm, f"Página {doc.page}")
    lienzo.restoreState()


def tabla_en_pdf(titulo, usuario, filtros, encabezados, filas):
    salida = io.BytesIO()
    hoja = landscape(A4) if len(encabezados) > 5 else A4
    doc = SimpleDocTemplate(salida, pagesize=hoja, title=titulo, author="RutasVenezuela",
                            leftMargin=1.5 * cm, rightMargin=1.5 * cm, topMargin=1.5 * cm, bottomMargin=1.8 * cm)

    partes = [Paragraph("RutasVenezuela", dato_estilo), texto(titulo, titulo_estilo),
              texto(f"Generado el {datetime.now():%d/%m/%Y a las %H:%M} por {usuario}", dato_estilo)]
    for etiqueta, valor in filtros:
        partes.append(texto(f"{etiqueta}: {valor}", dato_estilo))
    partes.append(texto(f"{len(filas)} fila(s)", dato_estilo))
    partes.append(Spacer(1, 0.4 * cm))

    datos = [[texto(e, cabecera_estilo) for e in encabezados]]
    datos += [[texto(v, celda_estilo) for v in f] for f in filas]
    if not filas:
        datos.append([texto("No hay resultados.", celda_estilo)] + [""] * (len(encabezados) - 1))
    tabla = Table(datos, colWidths=anchos(encabezados, filas, doc.width), repeatRows=1)
    tabla.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, 0), VERDE),
        ("ROWBACKGROUNDS", (0, 1), (-1, -1), [colors.white, CLARO]),
        ("LINEBELOW", (0, 0), (-1, -1), 0.25, colors.HexColor("#d5ddd8")),
        ("VALIGN", (0, 0), (-1, -1), "TOP"),
        ("TOPPADDING", (0, 0), (-1, -1), 4),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 4),
    ]))
    partes.append(tabla)
    doc.build(partes, onFirstPage=pie, onLaterPages=pie)
    return salida.getvalue()
