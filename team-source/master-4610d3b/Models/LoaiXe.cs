using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;

namespace LapTrinhWeb_QuanLiBanXeMay.Models
{
    public class LoaiXe
    {
        public int Id { get; set; }

        [Required(ErrorMessage = "Nhập tên loại xe"), StringLength(100)]
        [Display(Name = "Tên loại xe")]
        public string TenLoai { get; set; }

        [Display(Name = "Ảnh")]
        public string HinhAnh { get; set; }

        [Display(Name = "Thứ tự hiển thị")]
        public int ThuTu { get; set; }

        [Display(Name = "Hiển thị")]
        public bool HienThi { get; set; }

        public virtual ICollection<XeMay> XeMays { get; set; }
    }
}