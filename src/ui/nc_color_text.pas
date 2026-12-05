unit nc_color_text;

{ Emoji in colour. GDI draws the glyphs of Segoe UI Emoji in one colour (the
  text colour); Direct2D, asked for colour fonts, draws them as the font
  colours them. The candidate window draws an emoji candidate so
  (cs_emoji) and everything else with GDI. Direct2D draws onto the window's
  device context through a DC render target, at 96 DPI so that a DIP is a
  pixel. Without Direct2D, or before Windows 8.1, the callers draw with GDI as
  before. }

interface

uses
    Winapi.Windows, Vcl.Graphics;

const
    c_color_text_font_name = 'Segoe UI Emoji';

// The width in pixels of text set in the emoji font at an em of em_pixels; 0
// when DirectWrite cannot measure it.
function nc_color_text_width(const text: string; const em_pixels: Single): Integer;
// Draws text into bounds of dc, at the left and centred vertically, colour
// glyphs in colour and others in color. False when nothing was drawn.
function nc_draw_color_text(const dc: HDC; const text: string; const bounds: TRect;
    const em_pixels: Single; const color: TColor): Boolean;

implementation

uses
    System.SysUtils, System.Math, Winapi.D2D1, Winapi.DxgiFormat;

const
    // D2D1_DRAW_TEXT_OPTIONS_ENABLE_COLOR_FONT (Windows 8.1); the Delphi
    // headers stop at Windows 7.
    c_draw_text_enable_color_font = $00000004;

var
    g_factory_tried: Boolean;
    g_factory: ID2D1Factory;
    g_write_factory: IDWriteFactory;
    g_target: ID2D1DCRenderTarget;
    g_format: IDWriteTextFormat;
    g_format_size: Single;

function ensure_factories: Boolean;
var
    unknown: IUnknown;
begin
    if not g_factory_tried then
    begin
        g_factory_tried := True;
        try
            if Failed(D2D1CreateFactory(D2D1_FACTORY_TYPE_SINGLE_THREADED, IID_ID2D1Factory,
                nil, g_factory)) then
                g_factory := nil;
            if Succeeded(DWriteCreateFactory(DWRITE_FACTORY_TYPE_SHARED, IID_IDWriteFactory,
                unknown)) then
                g_write_factory := unknown as IDWriteFactory;
        except
            g_factory := nil;
            g_write_factory := nil;
        end;
    end;
    Result := (g_factory <> nil) and (g_write_factory <> nil);
end;

function text_format(const em_pixels: Single): IDWriteTextFormat;
begin
    Result := nil;
    if not ensure_factories or (em_pixels <= 0) then Exit;
    if (g_format = nil) or not SameValue(g_format_size, em_pixels) then
    begin
        g_format := nil;
        if Failed(g_write_factory.CreateTextFormat(c_color_text_font_name, nil,
            DWRITE_FONT_WEIGHT_NORMAL, DWRITE_FONT_STYLE_NORMAL, DWRITE_FONT_STRETCH_NORMAL,
            em_pixels, 'zh-cn', g_format)) then
        begin
            g_format := nil;
            Exit;
        end;
        g_format.SetWordWrapping(DWRITE_WORD_WRAPPING_NO_WRAP);
        g_format.SetParagraphAlignment(DWRITE_PARAGRAPH_ALIGNMENT_CENTER);
        g_format.SetTextAlignment(DWRITE_TEXT_ALIGNMENT_LEADING);
        g_format_size := em_pixels;
    end;
    Result := g_format;
end;

function nc_color_text_width(const text: string; const em_pixels: Single): Integer;
var
    format: IDWriteTextFormat;
    layout: IDWriteTextLayout;
    metrics: TDWriteTextMetrics;
begin
    Result := 0;
    if text = '' then Exit;
    format := text_format(em_pixels);
    if format = nil then Exit;
    if Failed(g_write_factory.CreateTextLayout(PWideChar(text), Length(text), format,
        100000, 100000, layout)) then Exit;
    if Failed(layout.GetMetrics(metrics)) then Exit;
    Result := Ceil(metrics.widthIncludingTrailingWhitespace);
end;

function nc_draw_color_text(const dc: HDC; const text: string; const bounds: TRect;
    const em_pixels: Single; const color: TColor): Boolean;
var
    format: IDWriteTextFormat;
    brush: ID2D1SolidColorBrush;
    rgb: COLORREF;
    hr: HResult;
begin
    Result := False;
    if (dc = 0) or (text = '') or IsRectEmpty(bounds) then Exit;
    GdiFlush;
    // Colour fonts in Direct2D: Windows 8.1 (6.3) and later.
    if not CheckWin32Version(6, 3) then Exit;
    format := text_format(em_pixels);
    if format = nil then Exit;
    try
        if g_target = nil then
            if Failed(g_factory.CreateDCRenderTarget(D2D1RenderTargetProperties(
                D2D1_RENDER_TARGET_TYPE_DEFAULT,
                D2D1PixelFormat(DXGI_FORMAT_B8G8R8A8_UNORM, D2D1_ALPHA_MODE_IGNORE), 96, 96),
                g_target)) then
            begin
                g_target := nil;
                Exit;
            end;
        if Failed(g_target.BindDC(dc, bounds)) then Exit;
        rgb := ColorToRGB(color);
        g_target.BeginDraw;
        try
            g_target.SetTransform(TD2DMatrix3x2F.Identity);
            if Succeeded(g_target.CreateSolidColorBrush(D2D1ColorF(GetRValue(rgb) / 255,
                GetGValue(rgb) / 255, GetBValue(rgb) / 255, 1), nil, brush)) then
            begin
                g_target.DrawText(PWideChar(text), Length(text), format,
                    D2D1RectF(0, 0, bounds.Width, bounds.Height), brush,
                    c_draw_text_enable_color_font);
                Result := True;
            end;
        finally
            hr := g_target.EndDraw;
        end;
        if Failed(hr) then
        begin
            // D2DERR_RECREATE_TARGET and the like: a new target next time.
            g_target := nil;
            Result := False;
        end;
    except
        g_target := nil;
        Result := False;
    end;
end;

end.
