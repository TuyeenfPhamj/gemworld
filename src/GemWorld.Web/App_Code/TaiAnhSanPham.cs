using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Text;

/// <summary>
/// Kiểm tra và chuẩn hóa ảnh sản phẩm tải lên từ quản trị (FileUpload) trước khi lưu nội dung vào ANH_SAN_PHAM.
/// <list type="bullet">
/// <item>Chỉ JPEG/PNG, tối đa 2 MB; phần mở rộng phải khớp chữ ký tệp; giải mã được; cạnh 600–4096 px, ≤ 16 triệu điểm ảnh.</item>
/// <item>Xoay theo EXIF, ghép nền trắng cho PNG trong suốt, tìm khung sản phẩm trên nền trơn rồi cắt vuông để sản phẩm nằm giữa
/// (cùng cách với scripts/ChuanHoaAnh.cs dùng cho ảnh catalog), xuất JPEG 1200 × 1200.</item>
/// </list>
/// Ảnh được tái mã hóa nên siêu dữ liệu (EXIF, vị trí GPS) và nội dung lạ trong tệp gốc không được lưu.
/// </summary>
public static class TaiAnhSanPham
{
    public const int DungLuongToiDa = 2 * 1024 * 1024;
    public const int CanhNhoNhat = 600;
    public const int CanhLonNhat = 4096;
    public const int CanhRa = 1200;
    private const long DiemAnhToiDa = 16000000;
    private const double TiLeChiem = 0.78;
    private const long ChatLuongJpeg = 90;

    /// <summary>Trả ảnh đã chuẩn hóa; null kèm <paramref name="loi"/> nếu tệp không đạt.</summary>
    public static AnhDaChuanHoa XuLy(string tenTep, byte[] duLieu, out string loi)
    {
        loi = null;
        if (duLieu == null || duLieu.Length == 0) { loi = "Tệp rỗng."; return null; }
        if (duLieu.Length > DungLuongToiDa) { loi = "Ảnh lớn hơn 2 MB."; return null; }

        string duoi = (Path.GetExtension(tenTep ?? "") ?? "").ToLowerInvariant();
        bool laJpeg = duLieu.Length > 3 && duLieu[0] == 0xFF && duLieu[1] == 0xD8 && duLieu[2] == 0xFF;
        bool laPng = duLieu.Length > 8 && duLieu.Take(8).SequenceEqual(new byte[] { 0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A });
        if (!((duoi == ".jpg" || duoi == ".jpeg") && laJpeg) && !(duoi == ".png" && laPng))
        {
            loi = "Chỉ nhận ảnh JPEG (.jpg) hoặc PNG (.png) đúng định dạng.";
            return null;
        }

        try
        {
            using (var vao = new MemoryStream(duLieu))
            using (Image goc = Image.FromStream(vao, false, true))
            {
                if (!(goc.RawFormat.Guid == ImageFormat.Jpeg.Guid && laJpeg) && !(goc.RawFormat.Guid == ImageFormat.Png.Guid && laPng))
                {
                    loi = "Nội dung tệp không phải ảnh JPEG/PNG hợp lệ.";
                    return null;
                }
                if (goc.Width > CanhLonNhat || goc.Height > CanhLonNhat || (long)goc.Width * goc.Height > DiemAnhToiDa)
                {
                    loi = "Ảnh quá lớn (tối đa 4096 px mỗi cạnh, 16 triệu điểm ảnh).";
                    return null;
                }
                if (Math.Min(goc.Width, goc.Height) < CanhNhoNhat)
                {
                    loi = "Ảnh quá nhỏ: cạnh ngắn cần ít nhất 600 px để hiển thị sắc nét.";
                    return null;
                }

                using (Bitmap phang = LamPhang(goc))
                {
                    XoayTheoExif(goc, phang);
                    byte[] ra = ChuanHoa(phang);
                    return new AnhDaChuanHoa
                    {
                        NoiDung = ra,
                        KieuNoiDung = "image/jpeg",
                        Rong = CanhRa,
                        Cao = CanhRa,
                        MaBam = BamHex(ra)
                    };
                }
            }
        }
        catch (ArgumentException)
        {
            loi = "Tệp ảnh bị hỏng hoặc không đọc được.";
            return null;
        }
        catch (OutOfMemoryException)
        {
            loi = "Tệp ảnh bị hỏng hoặc không đọc được.";
            return null;
        }
        catch (ExternalException)
        {
            loi = "Tệp ảnh bị hỏng hoặc không đọc được.";
            return null;
        }
    }

    /// <summary>Vẽ ảnh lên nền trắng 24 bit (PNG trong suốt không bị thành nền đen khi lưu JPEG).</summary>
    private static Bitmap LamPhang(Image goc)
    {
        var anh = new Bitmap(goc.Width, goc.Height, PixelFormat.Format24bppRgb);
        anh.SetResolution(96, 96);
        using (Graphics g = Graphics.FromImage(anh))
        {
            g.Clear(Color.White);
            g.DrawImage(goc, new Rectangle(0, 0, goc.Width, goc.Height));
        }
        return anh;
    }

    private static void XoayTheoExif(Image goc, Bitmap anh)
    {
        const int MaHuong = 0x0112;
        if (!goc.PropertyIdList.Contains(MaHuong)) return;
        PropertyItem p = goc.GetPropertyItem(MaHuong);
        if (p.Value == null || p.Value.Length < 2) return;
        switch (BitConverter.ToUInt16(p.Value, 0))
        {
            case 2: anh.RotateFlip(RotateFlipType.RotateNoneFlipX); break;
            case 3: anh.RotateFlip(RotateFlipType.Rotate180FlipNone); break;
            case 4: anh.RotateFlip(RotateFlipType.Rotate180FlipX); break;
            case 5: anh.RotateFlip(RotateFlipType.Rotate90FlipX); break;
            case 6: anh.RotateFlip(RotateFlipType.Rotate90FlipNone); break;
            case 7: anh.RotateFlip(RotateFlipType.Rotate270FlipX); break;
            case 8: anh.RotateFlip(RotateFlipType.Rotate270FlipNone); break;
        }
    }

    /// <summary>Cắt vuông quanh sản phẩm (nền trơn) hoặc giữa ảnh (ảnh cận cảnh), thu về 1200 × 1200 JPEG.</summary>
    private static byte[] ChuanHoa(Bitmap goc)
    {
        Color nen = MauNen(goc);
        Rectangle khung = KhungSanPham(goc, nen);
        bool canCanh = khung.Width <= 0 || (khung.Width > goc.Width * 0.9 && khung.Height > goc.Height * 0.9);
        int ngan = Math.Min(goc.Width, goc.Height);

        RectangleF vung;
        if (canCanh)
            vung = new RectangleF((goc.Width - ngan) / 2f, (goc.Height - ngan) / 2f, ngan, ngan);
        else
        {
            const int le = 6;
            bool chamMep = khung.Left <= le || khung.Top <= le || khung.Right >= goc.Width - le || khung.Bottom >= goc.Height - le;
            float c = (float)(Math.Max(khung.Width, khung.Height) / TiLeChiem);
            float tamX = khung.X + khung.Width / 2f, tamY = khung.Y + khung.Height / 2f;
            c = chamMep ? Math.Min(c, ngan) : Math.Max(c, ngan * 0.5f);
            if (c <= ngan)
            {
                tamX = Math.Max(c / 2f, Math.Min(goc.Width - c / 2f, tamX));
                tamY = Math.Max(c / 2f, Math.Min(goc.Height - c / 2f, tamY));
            }
            vung = new RectangleF(tamX - c / 2f, tamY - c / 2f, c, c);
        }

        using (var ra = new Bitmap(CanhRa, CanhRa, PixelFormat.Format24bppRgb))
        using (Graphics g = Graphics.FromImage(ra))
        using (var thuocTinh = new ImageAttributes())
        using (var luong = new MemoryStream())
        {
            g.Clear(nen);
            g.InterpolationMode = InterpolationMode.HighQualityBicubic;
            g.SmoothingMode = SmoothingMode.HighQuality;
            g.PixelOffsetMode = PixelOffsetMode.HighQuality;
            g.CompositingQuality = CompositingQuality.HighQuality;
            thuocTinh.SetWrapMode(WrapMode.TileFlipXY);
            RectangleF trong = RectangleF.Intersect(vung, new RectangleF(0, 0, goc.Width, goc.Height));
            float k = CanhRa / vung.Width;
            var dich = new RectangleF((trong.X - vung.X) * k, (trong.Y - vung.Y) * k, trong.Width * k, trong.Height * k);
            g.DrawImage(goc, Rectangle.Round(dich), trong.X, trong.Y, trong.Width, trong.Height, GraphicsUnit.Pixel, thuocTinh);

            ImageCodecInfo jpeg = ImageCodecInfo.GetImageEncoders().First(e => e.MimeType == "image/jpeg");
            using (var thamSo = new EncoderParameters(1))
            {
                thamSo.Param[0] = new EncoderParameter(System.Drawing.Imaging.Encoder.Quality, ChatLuongJpeg);
                ra.Save(luong, jpeg, thamSo);
            }
            return luong.ToArray();
        }
    }

    private static Color MauNen(Bitmap anh)
    {
        long r = 0, g = 0, b = 0;
        int n = 0;
        int o = Math.Max(4, anh.Width / 50);
        foreach (Point goc in new[] { new Point(0, 0), new Point(anh.Width - o, 0), new Point(0, anh.Height - o), new Point(anh.Width - o, anh.Height - o) })
            for (int x = goc.X; x < goc.X + o; x += 2)
                for (int y = goc.Y; y < goc.Y + o; y += 2)
                {
                    Color c = anh.GetPixel(x, y);
                    r += c.R; g += c.G; b += c.B; n++;
                }
        return Color.FromArgb((int)(r / n), (int)(g / n), (int)(b / n));
    }

    private static Rectangle KhungSanPham(Bitmap anh, Color nen)
    {
        var toan = new Rectangle(0, 0, anh.Width, anh.Height);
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
            int trai = Array.FindIndex(cot, v => v >= 2), phai = Array.FindLastIndex(cot, v => v >= 2);
            int tren = Array.FindIndex(hang, v => v >= 2), duoi = Array.FindLastIndex(hang, v => v >= 2);
            if (trai < 0 || tren < 0) return Rectangle.Empty;
            return Rectangle.FromLTRB(trai, tren, phai + 1, duoi + 1);
        }
        finally
        {
            anh.UnlockBits(dl);
        }
    }

    private static string BamHex(byte[] duLieu)
    {
        using (SHA256 sha = SHA256.Create())
        {
            var sb = new StringBuilder(64);
            foreach (byte b in sha.ComputeHash(duLieu)) sb.Append(b.ToString("x2"));
            return sb.ToString();
        }
    }
}

/// <summary>Ảnh đã kiểm tra và chuẩn hóa, sẵn sàng lưu vào ANH_SAN_PHAM.</summary>
public class AnhDaChuanHoa
{
    public byte[] NoiDung { get; set; }
    public string KieuNoiDung { get; set; }
    public int Rong { get; set; }
    public int Cao { get; set; }
    public string MaBam { get; set; }
}
