using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Web.Mvc;

namespace LapTrinhWeb_QuanLiBanXeMay.Models
{
    public class AdminVehicleCategoryRow
    {
        public int MaLoaiXe { get; set; }
        public string TenLoaiXe { get; set; }
        public bool HoatDong { get; set; }
        public int SoXe { get; set; }
    }

    public class AdminVehicleCategoryForm
    {
        public int? MaLoaiXe { get; set; }

        [Required(ErrorMessage = "Vui lòng nhập tên loại xe.")]
        [StringLength(100, ErrorMessage = "Tên loại xe tối đa 100 ký tự.")]
        [Display(Name = "Tên loại xe")]
        public string TenLoaiXe { get; set; }

        [Display(Name = "Đang hoạt động")]
        public bool HoatDong { get; set; }
    }

    public class AdminPromotionRow
    {
        public int MaKhuyenMai { get; set; }
        public string TenKhuyenMai { get; set; }
        public string TenXe { get; set; }
        public string KieuGiam { get; set; }
        public decimal GiaTri { get; set; }
        public DateTime BatDau { get; set; }
        public DateTime KetThuc { get; set; }
        public bool HoatDong { get; set; }
        public int SoChiTietDon { get; set; }
    }

    public class AdminPromotionPage
    {
        public IList<AdminPromotionRow> Promotions { get; set; }
    }

    public class AdminPromotionForm
    {
        public int? MaKhuyenMai { get; set; }

        [Required(ErrorMessage = "Vui lòng nhập tên khuyến mãi.")]
        [StringLength(150)]
        [Display(Name = "Tên khuyến mãi")]
        public string TenKhuyenMai { get; set; }

        [Required(ErrorMessage = "Vui lòng chọn xe.")]
        [Display(Name = "Xe áp dụng")]
        public int? MaXe { get; set; }

        [Required(ErrorMessage = "Vui lòng chọn kiểu giảm.")]
        [Display(Name = "Kiểu giảm")]
        public string KieuGiam { get; set; }

        [Display(Name = "Giá trị giảm")]
        public string GiaTri { get; set; }

        public decimal GiaTriDaPhanTich { get; set; }

        [Display(Name = "Bắt đầu")]
        [DisplayFormat(DataFormatString = "{0:yyyy-MM-ddTHH:mm}", ApplyFormatInEditMode = true)]
        public DateTime BatDau { get; set; }

        [Display(Name = "Kết thúc")]
        [DisplayFormat(DataFormatString = "{0:yyyy-MM-ddTHH:mm}", ApplyFormatInEditMode = true)]
        public DateTime KetThuc { get; set; }

        [Display(Name = "Đang hoạt động")]
        public bool HoatDong { get; set; }

        public IEnumerable<SelectListItem> XeOptions { get; set; }
    }

    public class AdminDeleteDependencyViewModel
    {
        public int Id { get; set; }
        public string Ten { get; set; }
        public bool HasDependencies { get; set; }
        public string DependencyMessage { get; set; }
    }
}
