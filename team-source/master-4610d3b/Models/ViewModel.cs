using System.Collections.Generic;

namespace LapTrinhWeb_QuanLiBanXeMay.Models
{
    public class TrangChuVM
    {
        public List<LoaiXe> LoaiXes { get; set; }
        public List<XeMay> XeNoiBat { get; set; }
    }

    public class DanhSachXeVM
    {
        public List<XeMay> Xes { get; set; }
        public List<LoaiXe> LoaiXes { get; set; }
        public int? LoaiXeId { get; set; }
        public int[] MucGia { get; set; }
        public string SapXep { get; set; }
        public string TuKhoa { get; set; }
        public int Trang { get; set; }
        public int TongTrang { get; set; }
    }
}