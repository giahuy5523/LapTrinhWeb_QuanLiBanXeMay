using System.ComponentModel.DataAnnotations;

namespace LapTrinhWeb_QuanLiBanXeMay.Models
{
    public class RegisterViewModel
    {
        [Required, StringLength(100)]
        [Display(Name = "Họ Tên")]
        public string HoTen { get; set; }

        [Required, EmailAddress, StringLength(254)]
        [Display(Name = "Email")]
        public string Email { get; set; }

        [Required, StringLength(128, MinimumLength = 6, ErrorMessage = "Mật khẩu phải có ít nhất 6 ký tự.")]
        [DataType(DataType.Password)]
        [Display(Name = "Mật khẩu")]
        public string MatKhau { get; set; }

        [Required, Compare("MatKhau", ErrorMessage = "Mật khẩu nhập lại không khớp.")]
        [DataType(DataType.Password)]
        [Display(Name = "Nhập lại mật khẩu")]
        public string NhapLaiMatKhau { get; set; }
    }

    public class LoginViewModel
    {
        [Required, EmailAddress, StringLength(254)]
        [Display(Name = "Email")]
        public string Email { get; set; }

        [Required, StringLength(128), DataType(DataType.Password)]
        [Display(Name = "Mật khẩu")]
        public string MatKhau { get; set; }

        [StringLength(2048)]
        public string ReturnUrl { get; set; }
    }
}
