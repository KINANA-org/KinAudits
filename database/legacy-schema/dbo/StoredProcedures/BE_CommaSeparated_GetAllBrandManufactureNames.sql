





-- Batch submitted through debugger: SQLQuery10.sql|7|0|C:\Users\ABDELA~1\AppData\Local\Temp\~vs73A8.sql
CREATE PROCEDURE [dbo].[BE_CommaSeparated_GetAllBrandManufactureNames]

@manufactureId             varchar(MAX),
@brandId	               varchar(MAX)
AS
BEGIN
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
declare @ManuName nvarchar(255)
declare @BrandName nvarchar(255)

Create Table #ParameterName(Id int identity(1,1),
manufactureName        varchar(150),
brandName            varchar(150)
)
While (Select Count(*) From @manuTable Where Processed = 0) != 0 
Begin
set @ManuName=''
set @BrandName=''
    Select Top 1 @Mvalue = value From @manuTable Where Processed = 0
	Select Top 1 @bvalue = value From @brandTable Where Processed = 0
    --Do some processing here

    Update @manuTable Set Processed = 1 Where Value = @Mvalue 
	Update @brandTable Set Processed = 1 Where Value = @bvalue 

Select @BrandName =brandNameEn from [dbo].[brands] Where [brandId] =@bvalue

IF(@bvalue!='-99' and @bvalue!='')
begin --@bvalue is not null
select @ManuName=  manufacturerNameEN from [dbo].[manufacturers] inner join brands 
							on brands.manufacturerId=manufacturers.manufacturerId
Where brands.brandId =@bvalue

end  --@bvalue is not null
Else 
select @ManuName=manufacturerNameEN from [dbo].[manufacturers] Where manufacturerId =@Mvalue


--IF(@Mvalue!='') 
begin

	Insert into #ParameterName
(
manufactureName,
brandName)
Values(
(@ManuName)+'',
(@BrandName)+''
)
end

End
--Select manufactureName+'-'+brandName from #ParameterName
--Select * from #ParameterName
--select * from @manuTable
--select * from @brandTable

Declare			@Output				Varchar(MAX)
SET @Output=''
While (Select Count(*) from #ParameterName)>0
BEGIN

IF (Select Top 1 brandName from #ParameterName) =''
begin
			SET @Output=@Output+(Select Top 1 manufactureName from #ParameterName)+' , '
			delete from #ParameterName where Id=(SELECT TOP 1 ID FROM #ParameterName)
end
ELSE
begin
		SET @Output =@Output+( Select Top 1  manufactureName+'-'+brandName from #ParameterName)+' , '
		delete from #ParameterName where Id=(SELECT TOP 1 ID FROM #ParameterName)
END

END
SELECT '' as 'Ids', @OUTPUT 'Names'
END

GO

