using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class Manufacturer
{
    public long ManufacturerId { get; set; }

    public string ManufacturerName { get; set; } = null!;

    public string ManufacturerNameEn { get; set; } = null!;

    public string? LogoImgPath { get; set; }

    public bool IsProvideCoolers { get; set; }

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual ICollection<Brand> Brands { get; set; } = new List<Brand>();

    public virtual ICollection<CampaignsManufacturer> CampaignsManufacturers { get; set; } = new List<CampaignsManufacturer>();

    public virtual ICollection<ManufacturersQuestion> ManufacturersQuestions { get; set; } = new List<ManufacturersQuestion>();
}
