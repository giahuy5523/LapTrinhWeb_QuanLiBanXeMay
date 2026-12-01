using System.ComponentModel.DataAnnotations;

namespace LapTrinhWeb_QuanLiBanXeMay.Models
{
    public class RegisterViewModel
    {
        [Required, StringLength(100), Display(Name = "Họ và tên")]
        public string HoTen { get; set; }

        [Required, EmailAddress, StringLength(254), Display(Name = "Email")]
        public string Email { get; set; }

        [Required, StringLength(128, MinimumLength = 12), Display(Name = "Mật khẩu")]
        [DataType(DataType.Password)]
        public string MatKhau { get; set; }

        [Required, Compare("MatKhau", ErrorMessage = "Mật khẩu nhập lại không khớp."), Display(Name = "Nhập lại mật khẩu")]
        [DataType(DataType.Password)]
        public string NhapLaiMatKhau { get; set; }
    }

    public class LoginViewModel
    {
        [Required, EmailAddress, StringLength(254), Display(Name = "Email")]
        public string Email { get; set; }

        [Required, StringLength(128), DataType(DataType.Password), Display(Name = "Mật khẩu")]
        public string MatKhau { get; set; }
    }
}
