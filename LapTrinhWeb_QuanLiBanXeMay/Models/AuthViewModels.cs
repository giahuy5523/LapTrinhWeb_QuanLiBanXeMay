using System.ComponentModel.DataAnnotations;

namespace LapTrinhWeb_QuanLiBanXeMay.Models
{
    public class RegisterViewModel
    {
        [Required, StringLength(100)]
        public string HoTen { get; set; }

        [Required, EmailAddress, StringLength(254)]
        public string Email { get; set; }

        [Required, StringLength(128, MinimumLength = 12)]
        [DataType(DataType.Password)]
        public string MatKhau { get; set; }

        [Required, Compare("MatKhau", ErrorMessage = "Mật khẩu nhập lại không khớp.")]
        [DataType(DataType.Password)]
        public string NhapLaiMatKhau { get; set; }
    }

    public class LoginViewModel
    {
        [Required, EmailAddress, StringLength(254)]
        public string Email { get; set; }

        [Required, StringLength(128), DataType(DataType.Password)]
        public string MatKhau { get; set; }
    }
}
