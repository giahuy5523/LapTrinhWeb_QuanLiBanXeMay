using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace LapTrinhWeb_QuanLiBanXeMay.Models
{
    public class XeMay
    {
        public int Id { get; set; }

        [Required, StringLength(100)]
        public string TenXe { get; set; }

        public decimal GiaGoc { get; set; }
        public bool NoiBat { get; set; }
        public DateTime NgayTao { get; set; }

        public int LoaiXeId { get; set; }
        public virtual LoaiXe LoaiXe { get; set; }

        public int? KhuyenMaiId { get; set; }          // null = không khuyến mãi
        public virtual KhuyenMai KhuyenMai { get; set; }

        public virtual ICollection<AnhXe> AnhXes { get; set; }

        // Tính từ khuyến mãi, không lưu vào DB
        [NotMapped]
        public int PhanTramGiam
        {
            get { return (KhuyenMai != null && KhuyenMai.DangDienRa) ? KhuyenMai.PhanTramGiam : 0; }
        }

        [NotMapped]
        public decimal GiaBan
        {
            get { return GiaGoc * (100 - PhanTramGiam) / 100; }
        }
    }

    public class AnhXe
    {
        public int Id { get; set; }
        public string DuongDan { get; set; }   // tên file trong Content/Img
        public int XeMayId { get; set; }
        public virtual XeMay XeMay { get; set; }
    }
}