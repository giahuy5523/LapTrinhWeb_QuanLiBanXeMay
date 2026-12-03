using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Web;
using System.Web.Mvc;

namespace LapTrinhWeb_QuanLiBanXeMay.Models
{
    public class AdminVehicleListPage
    {
        public IList<AdminVehicleListItem> Vehicles { get; set; }
        public int Page { get; set; }
        public int PageCount { get; set; }
        public int TotalCount { get; set; }
    }

    public class AdminVehicleListItem
    {
        public int MaXe { get; set; }
        public string TenXe { get; set; }
        public string TenLoaiXe { get; set; }
        public decimal GiaNiemYet { get; set; }
        public bool HoatDong { get; set; }
        public bool NoiBat { get; set; }
        public string Anh { get; set; }
    }

    public class AdminVehicleFormViewModel
    {
        public int? MaXe { get; set; }

        [Required(ErrorMessage = "Vui lòng nhập tên xe.")]
        [StringLength(150)]
        [Display(Name = "Tên xe")]
        public string TenXe { get; set; }

        [Required(ErrorMessage = "Vui lòng chọn loại xe.")]
        [Display(Name = "Loại xe")]
        public int? MaLoaiXe { get; set; }

        [Required(ErrorMessage = "Vui lòng nhập thương hiệu.")]
        [StringLength(50)]
        [Display(Name = "Thương hiệu")]
        public string ThuongHieu { get; set; }

        [Required(ErrorMessage = "Vui lòng nhập giá.")]
        [Range(typeof(decimal), "1", "999999999999999999", ErrorMessage = "Giá phải lớn hơn 0 và không vượt giới hạn cơ sở dữ liệu.")]
        [Display(Name = "Giá niêm yết")]
        public decimal GiaNiemYet { get; set; }

        [StringLength(4000)]
        [DataType(DataType.MultilineText)]
        [Display(Name = "Mô tả")]
        public string MoTa { get; set; }

        [StringLength(4000)]
        [DataType(DataType.MultilineText)]
        [Display(Name = "Thông số")]
        public string ThongSo { get; set; }

        [Display(Name = "Hoạt động")]
        public bool HoatDong { get; set; }

        [Display(Name = "Nổi bật")]
        public bool NoiBat { get; set; }

        [Display(Name = "Ảnh sản phẩm")]
        public HttpPostedFileBase ImageFile { get; set; }

        public string ExistingImage { get; set; }
        public IEnumerable<SelectListItem> LoaiXeOptions { get; set; }
        public IList<string> MauSacOptions { get; set; }
        public IList<AdminVehicleBranchStockInput> Branches { get; set; }
        public IList<AdminVehicleVariantInput> Variants { get; set; }
    }

    public class AdminVehicleVariantInput
    {
        public int? MaBienThe { get; set; }
        public string ExistingImage { get; set; }
        public HttpPostedFileBase ImageFile { get; set; }

        [Required(ErrorMessage = "Vui lòng nhập tên màu xe.")]
        [StringLength(60)]
        public string TenMau { get; set; }

        public IList<AdminVehicleBranchStockInput> Stocks { get; set; }
    }

    public class AdminVehicleBranchStockInput
    {
        public int MaChiNhanh { get; set; }
        public string TenChiNhanh { get; set; }
        [Range(0, 1000000, ErrorMessage = "Tồn kho phải từ 0 đến 1.000.000.")]
        public int SoLuongTon { get; set; }
    }

    public class AdminVehicleDeleteViewModel
    {
        public int MaXe { get; set; }
        public string TenXe { get; set; }
        public string Anh { get; set; }
        public bool HasDependencies { get; set; }
        public string DependencyMessage { get; set; }
    }
}
