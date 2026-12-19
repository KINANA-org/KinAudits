using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class Question
{
    public long QuestionId { get; set; }

    public long? DependQuestionId { get; set; }

    public string QuestionText { get; set; } = null!;

    public string QuestionTextEn { get; set; } = null!;

    public string QuestionShortText { get; set; } = null!;

    public long QuestionTypeId { get; set; }

    public long AnswerFormatId { get; set; }

    public long? ChoiceListId { get; set; }

    public bool IsVisitLog { get; set; }

    public bool? IsAppRecord { get; set; }

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual QuestionAnswerFormat AnswerFormat { get; set; } = null!;

    public virtual ICollection<BrandsQuestion> BrandsQuestions { get; set; } = new List<BrandsQuestion>();

    public virtual ChoiceList? ChoiceList { get; set; }

    public virtual Question? DependQuestion { get; set; }

    public virtual ICollection<Question> InverseDependQuestion { get; set; } = new List<Question>();

    public virtual ICollection<ManufacturersQuestion> ManufacturersQuestions { get; set; } = new List<ManufacturersQuestion>();

    public virtual ICollection<ProductsQuestion> ProductsQuestions { get; set; } = new List<ProductsQuestion>();

    public virtual QuestionType QuestionType { get; set; } = null!;

    public virtual ICollection<ReportsQuestion> ReportsQuestions { get; set; } = new List<ReportsQuestion>();

    public virtual ICollection<SurveysQuestion> SurveysQuestions { get; set; } = new List<SurveysQuestion>();
}
