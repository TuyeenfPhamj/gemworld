using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

/// <summary>
/// Chuẩn hóa ảnh sản phẩm chụp nền trơn: tìm khung bao sản phẩm (điểm ảnh khác màu nền),
/// cắt khung vuông trong phạm vi ảnh sao cho sản phẩm nằm giữa và món nhỏ được phóng lên gần cùng tỉ lệ, xuất JPEG cùng kích thước.
/// Ảnh cận cảnh (sản phẩm tràn gần hết khung) chỉ cắt vuông ở giữa.
/// Dùng bởi scripts/chuan-hoa-anh.ps1.
/// </summary>
public static class ChuanHoaAnh
{
    public static string XuLy(string nguon, string dich, int canh, double tiLeChiem, long chatLuong)
    {
        using (Bitmap goc = new Bitmap(nguon))
        {
            Color nen = MauNen(goc);
            Rectangle khung = KhungSanPham(goc, nen);
            bool canCanh = khung.Width > goc.Width * 0.9 && khung.Height > goc.Height * 0.9;

            RectangleF vung;
            const int le = 6;
            bool chamMep = khung.Left <= le || khung.Top <= le || khung.Right >= goc.Width - le || khung.Bottom >= goc.Height - le;
            if (canCanh || khung.Width <= 0)
            {
                int c = Math.Min(goc.Width, goc.Height);
                vung = new RectangleF((goc.Width - c) / 2f, (goc.Height - c) / 2f, c, c);
            }
            else
            {
                float c = (float)(Math.Max(khung.Width, khung.Height) / tiLeChiem);
                float tamX = khung.X + khung.Width / 2f, tamY = khung.Y + khung.Height / 2f;
                // Sản phẩm chạm mép (dây chuyền, nhíp): không nới ra ngoài ảnh để khỏi cắt ngang giữa khung.
                // Sản phẩm nằm gọn: nới khung để mọi món chiếm cùng tỉ lệ, phần thêm tô màu nền.
                if (chamMep)
                    c = Math.Min(c, Math.Min(goc.Width, goc.Height));
                else
                    c = Math.Max(c, Math.Min(goc.Width, goc.Height) * 0.5f);
                if (c <= Math.Min(goc.Width, goc.Height))
                {
                    tamX = Math.Max(c / 2f, Math.Min(goc.Width - c / 2f, tamX));
                    tamY = Math.Max(c / 2f, Math.Min(goc.Height - c / 2f, tamY));
                }
                vung = new RectangleF(tamX - c / 2f, tamY - c / 2f, c, c);
            }

            using (Bitmap ra = new Bitmap(canh, canh, PixelFormat.Format24bppRgb))
            using (Graphics g = Graphics.FromImage(ra))
            {
                g.Clear(nen);
                g.InterpolationMode = InterpolationMode.HighQualityBicubic;
                g.SmoothingMode = SmoothingMode.HighQuality;
                g.PixelOffsetMode = PixelOffsetMode.HighQuality;
                g.CompositingQuality = CompositingQuality.HighQuality;
                using (ImageAttributes thuocTinh = new ImageAttributes())
                {
                    // Giữ mép ảnh sắc khi nội suy. Phần khung vượt ngoài ảnh gốc giữ màu nền đã tô (g.Clear).
                    thuocTinh.SetWrapMode(WrapMode.TileFlipXY);
                    RectangleF trong = RectangleF.Intersect(vung, new RectangleF(0, 0, goc.Width, goc.Height));
                    float k = canh / vung.Width;
                    RectangleF dichVe = new RectangleF((trong.X - vung.X) * k, (trong.Y - vung.Y) * k, trong.Width * k, trong.Height * k);
                    g.DrawImage(goc, Rectangle.Round(dichVe), trong.X, trong.Y, trong.Width, trong.Height,
                        GraphicsUnit.Pixel, thuocTinh);
                }

                ImageCodecInfo jpeg = Array.Find(ImageCodecInfo.GetImageEncoders(), e => e.MimeType == "image/jpeg");
                using (EncoderParameters thamSo = new EncoderParameters(1))
                {
                    thamSo.Param[0] = new EncoderParameter(Encoder.Quality, chatLuong);
                    ra.Save(dich, jpeg, thamSo);
                }
            }
            return string.Format("{0}x{1} khung={2} {3}", goc.Width, goc.Height, khung, canCanh ? "can-canh" : chamMep ? "cham-mep" : "can-giua");
        }
    }

    private static Color MauNen(Bitmap anh)
    {
        long r = 0, g = 0, b = 0; int n = 0;
        int o = Math.Max(4, anh.Width / 50);
        foreach (Point goc in new[] { new Point(0, 0), new Point(anh.Width - o, 0), new Point(0, anh.Height - o), new Point(anh.Width - o, anh.Height - o) })
        {
            for (int x = goc.X; x < goc.X + o; x += 2)
                for (int y = goc.Y; y < goc.Y + o; y += 2)
                {
                    Color c = anh.GetPixel(x, y);
                    r += c.R; g += c.G; b += c.B; n++;
                }
        }
        return Color.FromArgb((int)(r / n), (int)(g / n), (int)(b / n));
    }

    /// <summary>Khung bao các điểm khác nền rõ rệt (bỏ qua bóng mờ), quét trên dữ liệu thô cho nhanh.</summary>
    private static Rectangle KhungSanPham(Bitmap anh, Color nen)
    {
        Rectangle toan = new Rectangle(0, 0, anh.Width, anh.Height);
        BitmapData dl = anh.LockBits(toan, ImageLockMode.ReadOnly, PixelFormat.Format24bppRgb);
        try
        {
            int buoc = dl.Stride;
            byte[] px = new byte[buoc * anh.Height];
            Marshal.Copy(dl.Scan0, px, 0, px.Length);
            int[] cot = new int[anh.Width], hang = new int[anh.Height];
            for (int y = 0; y < anh.Height; y += 2)
                for (int x = 0; x < anh.Width; x += 2)
                {
                    int i = y * buoc + x * 3;
                    int khac = Math.Abs(px[i + 2] - nen.R) + Math.Abs(px[i + 1] - nen.G) + Math.Abs(px[i] - nen.B);
                    if (khac > 60) { cot[x]++; hang[y]++; }
                }
            int nguong = 2;
            int trai = Array.FindIndex(cot, v => v >= nguong), phai = Array.FindLastIndex(cot, v => v >= nguong);
            int tren = Array.FindIndex(hang, v => v >= nguong), duoi = Array.FindLastIndex(hang, v => v >= nguong);
            if (trai < 0 || tren < 0) return Rectangle.Empty;
            return Rectangle.FromLTRB(trai, tren, phai + 1, duoi + 1);
        }
        finally
        {
            anh.UnlockBits(dl);
        }
    }
}
