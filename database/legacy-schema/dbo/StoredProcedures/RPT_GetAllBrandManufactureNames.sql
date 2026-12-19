


Create PROCEDURE [dbo].[RPT_GetAllBrandManufactureNames]
@manufactureId             varchar(250),
@brandId	               varchar(250)

AS
BEGIN
Declare @Output Varchar(MAX)
declare @manuTable as table (Id int identity(1,1),
Value nvarchar(10),
Processed bit DEFAULT 0)
insert into @manuTable (value) ( (SELECT  value  FROM rpt_FnSplit(@manufactureId)))

declare @brandTable as table (Id int identity(1,1),
Value nvarchar(10),
Processed bit DEFAULT 0)
insert into @brandTable (value) ( (SELECT  value  FROM rpt_FnSplit(@brandId)))

Declare @Mvalue nvarchar(10)
Declare @bvalue nvarchar(10)
Create Table #ParameterName(Id int identity(1,1),
manufactureName        varchar(150),
brandName            varchar(150)
)
While (Select Count(*) From @manuTable Where Processed = 0) > 0 
Begin
    Select Top 1 @Mvalue = value From @manuTable Where Processed = 0
	Select Top 1 @bvalue = value From @brandTable Where Processed = 0
    --Do some processing here

    Update @manuTable Set Processed = 1 Where Value = @Mvalue 
	Update @brandTable Set Processed = 1 Where Value = @bvalue 
IF(@Mvalue !='')
begin
	Insert into #ParameterName
(
manufactureName,
brandName)
Values(
(Select manufacturerNameEN from [dbo].[manufacturers] Where manufacturerId =@Mvalue)+'',
(Select brandNameEn from [dbo].[brands] Where [brandId] =@bvalue)+''
)
end

End
--Select manufactureName+'-'+brandName from  #ParameterName
SET @Output=''
While (Select Count(*) from #ParameterName)>0
BEGIN

IF (Select Top 1 brandName from #ParameterName) is null
begin
			SET @Output=@Output+(Select Top 1 manufactureName from #ParameterName)+' , '
			delete from #ParameterName where Id=(SELECT TOP(1) ID FROM #ParameterName)
end
ELSE
begin
		SET @Output =@Output+( Select Top 1  manufactureName+'-'+brandName from #ParameterName)+' , '
		delete from #ParameterName where Id=(SELECT TOP(1) ID FROM #ParameterName)
END
--select @Output
END
Create table #Result
(
Result varchar(MAX)
)
Insert into #Result (Result) Values (@Output)

Select * from #Result

END

GO

