using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace LapTrinhWeb_QuanLiBanXeMay.Models
{
    public class KhuyenMai
    {
        public int Id { get; set; }

        [Required(ErrorMessage = "Nhập tên khuyến mãi"), StringLength(150)]
        [Display(Name = "Tên khuyến mãi")]
        public string TenKhuyenMai { get; set; }

        [Display(Name = "Mô tả")]
        public string MoTa { get; set; }

        [Range(1, 90, ErrorMessage = "Phần trăm giảm từ 1 đến 90")]
        [Display(Name = "Giảm (%)")]
        public int PhanTramGiam { get; set; }

        [DataType(DataType.Date)]
        [Display(Name = "Ngày bắt đầu")]
        public DateTime NgayBatDau { get; set; }

        [DataType(DataType.Date)]
        [Display(Name = "Ngày kết thúc")]
        public DateTime NgayKetThuc { get; set; }

        [Display(Name = "Kích hoạt")]
        public bool TrangThai { get; set; }

        public virtual ICollection<XeMay> XeMays { get; set; }

        [NotMapped]
        public bool DangDienRa
        {
            get
            {
                return TrangThai && DateTime.Now >= NgayBatDau.Date
                                 && DateTime.Now < NgayKetThuc.Date.AddDays(1);
            }
        }

        [NotMapped]
        public string TinhTrang
        {
            get
            {
                if (!TrangThai) return "Tạm tắt";
                if (DateTime.Now < NgayBatDau.Date) return "Sắp diễn ra";
                if (DateTime.Now >= NgayKetThuc.Date.AddDays(1)) return "Đã kết thúc";
                return "Đang diễn ra";
            }
        }
    }
}