using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace LapTrinhWeb_QuanLiBanXeMay.Models
{
    public class VehicleListItem
    {
        public int MaXe { get; set; }
        public string Slug { get; set; }
        public string TenXe { get; set; }
        public string ThuongHieu { get; set; }
        public decimal GiaNiemYet { get; set; }
        public decimal GiaBan { get; set; }
        public bool NoiBat { get; set; }
        public string Anh { get; set; }
        public string AnhHover { get; set; }
    }

    public class VehicleListPage
    {
        public List<VehicleListItem> Xes { get; set; }
        public List<LoaiXe> LoaiXes { get; set; }
        public int? MaLoaiXe { get; set; }
        public int[] MucGia { get; set; }
        public string SapXep { get; set; }
        public int Trang { get; set; }
        public int TongTrang { get; set; }
        public int TongSo { get; set; }
        public string TieuDe { get; set; }
    }
}